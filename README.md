# art-website — Plastic Artist Portfolio

A single-page portfolio website to showcase photos of a plastic artist's work, published at **https://estherquispe.click**.

## Architecture

![AWS architecture diagram](infrastructure/docs/Diagram.jpg)

The editable source of the diagram is [`architecture.drawio`](architecture.drawio). You can open it with [draw.io](https://app.diagrams.net) or the draw.io desktop app.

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

### AWS services

| Service | Purpose |
|---------|---------|
| Amazon S3 | Private storage for `index.html` + `pictures/` (read only by CloudFront) |
| Amazon CloudFront (Free flat-rate plan) | CDN, HTTPS, HTTP → HTTPS redirect, caching, managed security headers, Origin Access Control to S3 |
| AWS Certificate Manager | TLS certificate for `estherquispe.click` |
| Amazon Route 53 | DNS for the domain |
| AWS IAM (OIDC provider + role) | Keyless deployments from GitHub Actions |
| AWS WAF | Web ACL attached to CloudFront (required by the Free plan): IP reputation, common exploits, known bad inputs, rate limiting per IP |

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
│           ├── dns/                       # Route 53, ACM certificate, CloudFront
│           └── waf/                       # AWS WAF web ACL for CloudFront
├── architecture.drawio                    # Editable architecture diagram
└── README.md
```

## Infrastructure (Terraform)

All the AWS resources are defined in `infrastructure/terraform/environments/dev`, which uses the `s3`, `dns`, `iam` and `waf` modules. The modules pass values to each other (for example, the CloudFront distribution ARN goes into the bucket policy), so there are no IDs to copy by hand.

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
- Contact form (demo — shows an alert on submit).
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

- The contact form is a demo and does not send real emails. To make it functional, connect it to a backend service or a form provider (e.g., Formspree, Netlify Forms).

## Technologies

- HTML5, CSS3 (Flexbox, Grid, CSS variables), vanilla JavaScript
- AWS: S3, CloudFront, ACM, Route 53, IAM, WAF
- Terraform
- GitHub Actions
