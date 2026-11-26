# Lightweight nginx image to serve the static site locally
FROM nginx:alpine

# Remove default nginx static content
RUN rm -rf /usr/share/nginx/html/*

# nginx config: serve index.html; serve pictures/ from a local folder when one
# is mounted, otherwise fetch them from the live site (https://estherquispe.click)
COPY nginx.conf /etc/nginx/conf.d/default.conf

# The images are not in this repo (they live only in S3), so only index.html
# goes into the image. To use local copies, mount them at run time:
#   docker run -v "$PWD/pictures:/usr/share/nginx/html/pictures:ro" ...
COPY index.html /usr/share/nginx/html/index.html

EXPOSE 80

# nginx runs in the foreground by default in this image
CMD ["nginx", "-g", "daemon off;"]
