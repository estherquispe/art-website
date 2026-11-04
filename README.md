# Plastic Artist Portfolio — Web Page

A single-page portfolio website to showcase photos of a plastic artist's work.

## Files

- `index.html` — The complete website (HTML + CSS + JavaScript in one file).
- `README.md` — This documentation.

## How to view

1. Open `index.html` in any modern web browser (Chrome, Firefox, Edge, Safari).
   - Double-click the file, or drag it into a browser window.
2. No installation, server, or build step is required.

## Features

- Sticky navigation bar with smooth scrolling.
- Hero section with a featured image.
- Gallery grid with category filters (All / Sculpture / Installation / Mixed Media).
- Click any photo to open a full-size **lightbox** view.
- About section with artist biography placeholder.
- Contact form (demo — shows an alert on submit).
- Responsive layout for mobile and desktop.

## How to customize

### Replace placeholder images
## Run with Docker

Build the image:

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

All images currently use `https://picsum.photos/seed/...`. Replace these URLs with paths to your own images, e.g.:

```html
<img src="images/my-artwork.jpg" alt="My Artwork" />
```

Place your image files in an `images/` folder next to `index.html`.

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
- `seed`: used to build the placeholder image URL; replace with your own image path logic if needed.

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
- Images are loaded from an external placeholder service; replace them with your own hosted images for production.

## Technologies

- HTML5
- CSS3 (Flexbox, Grid, CSS variables)
- Vanilla JavaScript (no frameworks or dependencies)
EOF
echo done# art-website
