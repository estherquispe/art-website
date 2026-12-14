# art-website — Plastic Artist Portfolio

A single-page portfolio website to showcase photos of a plastic artist's work, published at **https://estherquispe.click**.

## Architecture

![AWS architecture diagram](infrastructure/docs/Diagram.jpg)

The editable source of the diagram is [`architecture.drawio`](architecture.drawio). You can open it with [draw.io](https://app.diagrams.net) or the draw.io desktop app.

The diagram only shows the services and how they connect; the sections below explain each step. The arrow colors match the flows: red for deploy, dark blue for website requests, orange for the contact form and pink for monitoring and alerts.

### Deploy flow (GitHub → AWS)

1. A `git push` to `main` that changes `website/index.html` triggers the **GitHub Actions** workflow [`deploy-website.yml`](.github/workflows/deploy-website.yml).
2. The workflow authenticates with an **OIDC token**. AWS has no long-lived access keys stored in GitHub.
3. The **IAM OIDC Provider** validates the token and the workflow assumes the **IAM deploy role**. The role only trusts this repository's `main` branch. It can only upload/read objects in the website bucket and invalidate the site's CloudFront distribution.
4. The workflow uploads `index.html` to the **S3 bucket** `estherquispe.click` with `aws s3 cp`.
5. The workflow invalidates the **CloudFront** cache for `/index.html` and `/`, so visitors see the new version right away.

> The images live only in the bucket (`pictures/...`), not in this repo. That is why the workflow uploads only `index.html` and never uses `aws s3 sync --delete`.

### Request flow (visitor → website)

1. The visitor's browser resolves `estherquispe.click` in **Route 53** (an A alias record pointing to CloudFront).
2. **AWS WAF** inspects every request at the CloudFront edge. Requests that match a blocking rule get a `403`; the rest go on (see [AWS WAF](#aws-waf)).
3. **CloudFront** serves the site over HTTPS, using a TLS certificate from **AWS Certificate Manager** (DNS validated). HTTP requests are redirected to HTTPS, and responses are cached, compressed, and sent with the AWS managed security headers policy (HSTS, X-Frame-Options, X-Content-Type-Options, Referrer-Policy). The Content-Security-Policy is a `<meta>` tag in `index.html`, because the Free plan only allows managed response headers policies.
4. CloudFront fetches the content from the **private S3 bucket** over HTTPS, signing each request with **Origin Access Control (OAC)**. The bucket blocks all public access, so the content can only be reached through CloudFront.

### Contact form flow (visitor → email)

1. The contact form sends `POST /api/contact` (JSON) to the same domain. The browser adds the SHA-256 of the body in the `x-amz-content-sha256` header, which OAC needs to sign a request with a body.
2. **AWS WAF** checks the request like any other (see [AWS WAF](#aws-waf)).
3. **CloudFront** sends `/api/*` to the **Lambda function URL** origin, without caching (managed `CachingDisabled` and `AllViewerExceptHostHeader` policies). It signs the request with a second **OAC** (type `lambda`). The function URL uses `AWS_IAM` auth and only this distribution may invoke it, so it cannot be called directly from the internet.
4. The **Lambda** function (Python 3.13, arm64) accepts only `POST` with `Origin: https://estherquispe.click`, validates the fields, removes control characters (no header injection) and drops messages that fill the hidden honeypot field.
5. The function sends the message with **Amazon SES** from `contact@estherquispe.click` to the site owner, with the visitor's address as `Reply-To`. Its IAM role can only call `ses:SendEmail` with that `From` address, and write its own logs.
6. The function logs go to **CloudWatch Logs** (14 days). It never logs the message or the visitor's address.
7. If an email bounces, gets a complaint or is rejected, SES publishes the event to an **SNS topic**, which emails the site owner.

### Monitoring flow (alerts → site owner)

1. An **external uptime monitor** (free plan of a service such as UptimeRobot or Better Stack, not managed by Terraform) requests `https://estherquispe.click` every 5 minutes and emails the site owner if the site does not answer. It checks from outside AWS, like a visitor, so it also catches DNS and certificate problems. CloudWatch alone cannot do this: CloudFront metrics only change when someone visits.
2. **CloudWatch alarms** watch the site and the contact form:
   - CloudFront: 5 or more server errors (5xx) in 5 minutes. The alarm counts errors instead of using a rate, because with little traffic a single error is already a high rate.
   - Lambda: any error or throttle of the contact form function in 5 minutes.
   - SES: bounce rate of 5% or more, or complaint rate of 0.1% or more. Above these values AWS may review the account or pause sending.
3. Each alarm publishes to the **SNS topic** `art-website-dev-alerts`, which emails the site owner when an alarm fires and again when it goes back to OK.
4. **AWS Budgets** emails the site owner when the monthly cost passes 85% or 100% of $10, or when the forecast passes 100%. This budget was created in the console; the Terraform `monitoring` module can create one instead (`monthly_budget_usd`).

There is no Route 53 health check on purpose: its checkers would send about 1.3 million requests a month, more than the 1 million included in the CloudFront Free plan, and HTTPS checks cost extra.

### AWS services

| Service | Purpose |
|---------|---------|
| Amazon S3 | Private storage for `index.html` + `pictures/` (read only by CloudFront) |
| Amazon CloudFront (Free flat-rate plan) | CDN, HTTPS, HTTP → HTTPS redirect, caching, managed security headers, Origin Access Control to S3 |
| AWS Certificate Manager | TLS certificate for `estherquispe.click` |
| Amazon Route 53 | DNS for the domain |
| AWS IAM (OIDC provider + role) | Keyless deployments from GitHub Actions |
| AWS WAF | Web ACL attached to CloudFront (required by the Free plan): IP reputation, common exploits, known bad inputs, rate limiting per IP |
| AWS Lambda (function URL) | Contact form backend behind CloudFront (`/api/*`), only callable by the distribution (OAC + `AWS_IAM` auth) |
| Amazon SES | Sends the contact form emails from the verified domain (DKIM, custom MAIL FROM, DMARC) |
| Amazon SNS | Emails the site owner about SES bounces, complaints and rejects, and about CloudWatch alarms |
| Amazon CloudWatch Logs | Contact form function logs (14 days) |
| Amazon CloudWatch alarms | Email alerts: site server errors (5xx), contact form errors and throttles, SES bounce and complaint rates |
| AWS Budgets | Monthly cost alert for the account |

All resources live in `us-east-1` and are managed with Terraform.

## Repository structure

```
.
├── .github/workflows/deploy-website.yml   # CI/CD: upload index.html to S3
├── website/
│   ├── index.html                         # The complete website (HTML + CSS + JS)
│   ├── Dockerfile                         # Run the site locally with Docker
│   └── nginx.conf                         # Local nginx config (pictures/ from mount or live site)
├── infrastructure/
│   ├── docs/Diagram.jpg                   # Architecture diagram
│   └── terraform/
│       ├── bootstrap/                     # One-time: S3 bucket for the Terraform state
│       ├── environments/
│       │   ├── dev/                       # The live site: uses the modules (run Terraform here)
│       │   └── prod/                      # Reserved for a future production environment
│       └── modules/
│           ├── s3/                        # Private bucket, CloudFront-only (OAC) policy
│           ├── iam/                       # GitHub OIDC trust + deploy role
│           ├── dns/                       # Route 53, ACM certificate, CloudFront (+ /api/* to Lambda)
│           ├── waf/                       # AWS WAF web ACL for CloudFront
│           ├── ses/                       # SES domain identity, DNS records, configuration set, SNS topic
│           ├── contact/                   # Contact form Lambda (src/contact.py), function URL, IAM role
│           └── monitoring/                # CloudWatch alarms, alerts SNS topic, monthly cost budget
├── architecture.drawio                    # Editable architecture diagram
└── README.md
```

## Infrastructure (Terraform)

All the AWS resources are defined in `infrastructure/terraform/environments/dev`, which uses the `s3`, `dns`, `iam`, `waf`, `ses` and `contact` modules. The modules pass values to each other (for example, the CloudFront distribution ARN goes into the bucket policy), so there are no IDs to copy by hand.

The Terraform state is stored in the S3 bucket `art-website-tfstate-estherquispe`, with versioning and native S3 locking. That bucket is created once from `infrastructure/terraform/bootstrap`.

```bash
cd infrastructure/terraform/environments/dev
terraform init      # first time only
terraform plan      # review the changes
terraform apply     # apply them
```

All resources are tagged `Project = art-website`, `Environment = dev`, `ManagedBy = terraform` (set once in `version.tf`).

### AWS WAF

The `waf` module manages the AWS WAF web ACL (`CLOUDFRONT` scope) attached to the distribution, with four blocking rules:

| Priority | Rule | What it does |
|----------|------|--------------|
| 10 | `AWSManagedRulesAmazonIpReputationList` | Blocks IPs that AWS threat intelligence marks as malicious |
| 20 | `AWSManagedRulesCommonRuleSet` | Protects against common web exploits (OWASP Top 10 style) |
| 30 | `AWSManagedRulesKnownBadInputsRuleSet` | Blocks request patterns used to exploit known vulnerabilities (e.g. Log4j) |
| 40 | `RateLimitPerIP` | Blocks an IP that sends more than 1000 requests in 5 minutes |

The distribution is on the **CloudFront Free flat-rate plan**. That plan includes WAF at no extra cost, allows up to 5 rules, and requires a web ACL to stay attached to the distribution. So `enable_waf` defaults to `true`.

- The web ACL `CreatedByCloudFront-fac765c6` was created by CloudFront when the distribution was subscribed to the Free plan (2026-11-30). Terraform manages it under that name (`web_acl_name`). Changing the name would replace the web ACL.
- The Free plan subscription itself was done in the console and is not managed by Terraform (it needs AWS provider v6).
- Only set `enable_waf = false` after switching the distribution back to pay-as-you-go. There, a web ACL with these rules costs about $9/month.

### Amazon SES and the contact form

The `ses` module sets up email for the domain, with all DNS records in the existing Route 53 zone:

- **Domain identity** `estherquispe.click` with Easy DKIM (3 CNAME records, 2048-bit keys).
- **Custom MAIL FROM** domain `mail.estherquispe.click` (MX + SPF records), so SPF aligns with the domain for DMARC.
- **DMARC** record `_dmarc.estherquispe.click` (policy `none` by default, set with `dmarc_policy`).
- **Configuration set** `art-website-dev`: TLS required, reputation metrics, and addresses that bounce or complain are suppressed automatically.
- **SNS topic** `art-website-dev-events` for bounce, complaint, reject and rendering failure events, with an optional email subscription. It is not KMS encrypted on purpose: SES cannot publish to a topic that uses the AWS managed key, and the events hold no secrets.
- **Recipient identities**: while the account is in the SES sandbox, SES only delivers to verified addresses, so the contact recipient is verified too.

The `contact` module creates the Lambda function, its function URL, log group and IAM role. The `dns` module adds the Lambda origin and the `/api/*` behavior to CloudFront only when the contact form is enabled.

The email addresses are personal, so they have no defaults (this repository is public). Set them in `environments/dev/terraform.tfvars`, which is ignored by git:

```hcl
contact_recipient_email = "you@example.com"   # receives the contact form messages
notification_email      = "you@example.com"   # receives SES bounce/complaint notifications (optional)
```

After the first `terraform apply`:

1. Click the verification link SES sends to the recipient address (needed while in the SES sandbox).
2. Confirm the SNS subscription email.

| Variable | Default | What it does |
|----------|---------|--------------|
| `enable_contact_form` | `true` | Creates the Lambda function and the `/api/*` CloudFront behavior |
| `contact_sender_name` | `"Art website"` | Display name in the `From` header |
| `dmarc_policy` | `"none"` | DMARC policy: `none`, `quarantine` or `reject` |
| `contact_api_rate_limit` | `null` | Extra WAF rate rule for `/api/` only. Must stay `null` on the CloudFront Free plan (it rejects rate rules with a scope-down statement); the general `RateLimitPerIP` rule still applies |

## How to view locally

1. Open `website/index.html` in any modern web browser (Chrome, Firefox, Edge, Safari).
2. No installation, server, or build step is required.

## Run with Docker

From the `website/` folder, build the image:

```bash
docker build -t plastic-artist-site .
```

Run the container:

```bash
docker run -d -p 8080:80 plastic-artist-site
```

Then open http://localhost:8080 in your browser.

The images are not in this repo (they live only in S3). By default, the container gets them from the live site (https://estherquispe.click). To work offline, or to test new images before uploading them, put them in `website/pictures/` (ignored by git) and mount the folder:

```bash
docker run -d -p 8080:80 -v "$PWD/pictures:/usr/share/nginx/html/pictures:ro" plastic-artist-site
```

A local image is used when it exists; any image that is missing locally still comes from the live site.

Stop the container:

```bash
docker stop $(docker ps -q --filter ancestor=plastic-artist-site)
```

## Features

- Sticky navigation bar with smooth scrolling.
- Hero section with a featured image.
- Gallery grid with category filters (All / Sculpture / Installation / Mixed Media).
- Click any photo to open a full-size **lightbox** view.
- About section with artist biography placeholder.
- Contact form that emails the site owner (CloudFront → Lambda → Amazon SES), with a honeypot field against bots.
- Responsive layout for mobile and desktop.

## How to customize

### Replace images

Replace the image URLs with paths to your own images, e.g.:

```html
<img src="images/my-artwork.jpg" alt="My Artwork" />
```

### Edit gallery items
In the `<script>` section, edit the `works` array:

```js
const works = [
  { title: "Your Title", cat: "sculpture", seed: "your-image" },
  ...
];
```

- `title`: display name of the artwork.
- `cat`: category used by the filters (`sculpture`, `installation`, or `mixed`).
- `seed`: used to build the image URL; replace with your own image path logic if needed.

### Edit artist info
Update the "About the Artist" section text and the hero title in `index.html`.

### Change colors
Edit the CSS variables in the `:root` block at the top of the `<style>` section:

```css
:root {
  --bg: #0e0e10;
  --fg: #f5f5f5;
  --accent: #e8c07d;
}
```

## Limitations

- The contact form only works on the live site (it needs CloudFront and the Lambda function). Locally, with a file or Docker, sending a message shows an error.
- While the AWS account is in the SES sandbox, emails can only go to verified addresses, with a limit of 200 emails per day.

## Technologies

- HTML5, CSS3 (Flexbox, Grid, CSS variables), vanilla JavaScript
- AWS: S3, CloudFront, ACM, Route 53, IAM, WAF, Lambda, SES, SNS, CloudWatch (Logs, alarms), Budgets
- Python (contact form Lambda)
- Terraform
- GitHub Actions
