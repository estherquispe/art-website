# Use a lightweight nginx image to serve the static site
FROM nginx:alpine

# Remove default nginx static content
RUN rm -rf /usr/share/nginx/html/*

# Copy the website files into the nginx web root
# Gallery images are now in a "pictures/" subdirectory
COPY index.html /usr/share/nginx/html/index.html
COPY pictures/ /usr/share/nginx/html/pictures/

# Expose HTTP port
EXPOSE 80

# nginx runs in the foreground by default in this image
CMD ["nginx", "-g", "daemon off;"]