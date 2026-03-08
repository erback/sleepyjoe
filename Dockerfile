FROM php:8.3-cli-alpine

# Install Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Install git (required by Composer for some packages)
RUN apk add --no-cache git

# Set working directory
WORKDIR /app

# Copy everything first (hyde binary needed for composer post-install scripts)
COPY . .

# Install PHP dependencies (including dev dependencies for hyde serve)
RUN composer install --optimize-autoloader --no-interaction

# Run the patch script to fix realtime compiler
RUN php patches/fix-realtime-compiler.php

# Expose port 8080 for hyde serve
EXPOSE 8080

# Default command: serve the site
CMD ["php", "hyde", "serve", "--host=0.0.0.0"]
