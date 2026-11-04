# Deployment Guide — Esther Quispe Portfolio

## Recommended AWS setup (Argentina audience, low cost)

Since the audience is in Argentina and CloudFront is unnecessary, host the site as a **static website on Amazon S3** in the closest region: **South America (São Paulo) — `sa-east-1`**.

### Prerequisites
- An AWS account.
- AWS CLI installed and configured (`aws configure`).

### 1. Create the S3 bucket
```bash
aws s3 mb s3://esther-quispe-portfolio --region sa-east-1
```
(Use a globally unique bucket name.)

### 2. Enable static website hosting
```bash
aws s3 website s3://esther-quispe-portfolio --index-document index.html
```

### 3. Make objects publicly readable
Create a bucket policy (replace the bucket name):
```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "PublicRead",
    "Effect": "Allow",
    "Principal": "*",
    "Action": "s3:GetObject",
    "Resource": "arn:aws:s3:::esther-quispe-portfolio/*"
  }]
}
```
Apply it:
```bash
aws s3api put-bucket-policy --bucket esther-quispe-portfolio --policy file://policy.json
```

### 4. Upload the site
From the project folder:
```bash
aws s3 sync . s3://esther-quispe-portfolio --exclude "Dockerfile" --exclude "README.md" --exclude "DEPLOYMENT.md"
```

### 5. Access the site
The site will be available at:
```
http://esther-quispe-portfolio.s3-website-sa-east-1.amazonaws.com
```

### Optional: auto-deploy from Git
Add a GitHub Actions workflow that runs `aws s3 sync` on every push to `main`, so updates are published automatically.

### Cost
S3 static hosting costs only a few cents per month for a small site with low traffic — no servers or containers required.

### 6. Point the Route 53 domain `estherquispe.click` to S3
In the Route 53 console, create a record for `estherquispe.click`:
- **Record type:** A
- **Alias:** Yes
- **Route traffic to:** Alias to S3 website endpoint
- **Region:** us-east-1
- **S3 endpoint:** `http://estherquispe.click.s3-website-us-east-1.amazonaws.com`

> Note: S3 static website endpoints only support HTTP. If you later need HTTPS on the custom domain, you would need CloudFront in front (or use AWS Amplify, which provides HTTPS automatically). For HTTP-only, the above is enough.