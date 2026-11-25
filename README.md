# art-website — Plastic Artist Portfolio

A single-page portfolio website to showcase photos of a plastic artist's work, published at **https://estherquispe.click**.

## Architecture

![AWS architecture diagram](infrastructure/docs/Diagram.jpg)

The editable source of the diagram is [`architecture.drawio`](architecture.drawio). You can open it with [draw.io](https://app.diagrams.net) or the draw.io desktop app.

### Deploy flow (GitHub → AWS)

1. A `git push` to `main` that changes `website/index.html` triggers the **GitHub Actions** workflow [`deploy-website.yml`](.github/workflows/deploy-website.yml).
2. The workflow authenticates with an **OIDC token**. AWS has no long-lived access keys stored in GitHub.
3. The **IAM OIDC Provider** validates the token and the workflow assumes the **IAM deploy role**. The role only trusts this repository's `main` branch and only allows S3 object operations on the website bucket.
4. The workflow uploads `index.html` to the **S3 bucket** `estherquispe.click` with `aws s3 cp`.

> The images live only in the bucket (`pictures/...`), not in this repo. That is why the workflow uploads only `index.html` and never uses `aws s3 sync --delete`.

### Request flow (visitor → website)

1. The visitor's browser resolves `estherquispe.click` in **Route 53** (an A alias record pointing to CloudFront).
2. **CloudFront** serves the site over HTTPS, using a TLS certificate from **AWS Certificate Manager** (DNS validated). HTTP requests are redirected to HTTPS, and responses are cached and compressed.
3. CloudFront fetches the content from the **S3 static website endpoint** (HTTP origin).

### AWS services

| Service | Purpose |
|---------|---------|
| Amazon S3 | Static website hosting (`index.html` + `pictures/`) |
| Amazon CloudFront | CDN, HTTPS, HTTP → HTTPS redirect, caching |
| AWS Certificate Manager | TLS certificate for `estherquispe.click` |
| Amazon Route 53 | DNS for the domain |
| AWS IAM (OIDC provider + role) | Keyless deployments from GitHub Actions |

All resources live in `us-east-1` and are managed with Terraform.

## Repository structure

```
.
├── .github/workflows/deploy-website.yml   # CI/CD: upload index.html to S3
├── website/
│   ├── index.html                         # The complete website (HTML + CSS + JS)
│   └── Dockerfile                         # Run the site locally with Docker
├── infrastructure/
│   ├── docs/Diagram.jpg                   # Architecture diagram
│   └── modules/
│       ├── s3/                            # Bucket, website config, public read policy
│       ├── iam/                           # GitHub OIDC trust + deploy role
│       └── dns/                           # Route 53, ACM certificate, CloudFront
├── architecture.drawio                    # Editable architecture diagram
├── DEPLOYMENT.md                          # Manual deployment guide
└── README.md
```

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
- CloudFront caches pages for up to 1 hour, and the workflow does not invalidate the cache yet, so a new deploy can take up to an hour to show.

## Technologies

- HTML5, CSS3 (Flexbox, Grid, CSS variables), vanilla JavaScript
- AWS: S3, CloudFront, ACM, Route 53, IAM
- Terraform
- GitHub Actions
