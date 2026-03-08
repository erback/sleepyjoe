#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Ärgel i datan — deploy to Scaleway Object Storage (S3-compatible)
# ---------------------------------------------------------------------------
# Prerequisites:
#   - AWS CLI installed (works with Scaleway's S3-compatible API)
#   - ~/.aws/credentials with a [scaleway] profile containing your
#     Scaleway Access Key and Secret Key
#
# Usage:
#   ./deploy.sh                   # deploy to bucket defined in BUCKET below
#   ./deploy.sh my-other-bucket   # override bucket name via argument
# ---------------------------------------------------------------------------

BUCKET="${1:-argel-i-datan}"
REGION="par-1"
ENDPOINT="https://s3.${REGION}.scaleway.com"
PROFILE="scaleway"
OUTPUT_DIR="_site"

# -- Build ------------------------------------------------------------------
echo "Building site..."
if command -v docker-compose &> /dev/null; then
    # Use Docker if available
    docker-compose --profile tools run --rm build
else
    # Fall back to local PHP
    php hyde build
fi

# -- Sync to Scaleway -------------------------------------------------------
echo "Deploying to s3://${BUCKET} (${REGION})..."
aws s3 sync "${OUTPUT_DIR}/" "s3://${BUCKET}/" \
    --endpoint-url "${ENDPOINT}" \
    --profile "${PROFILE}" \
    --delete \
    --cache-control "public, max-age=3600" \
    --content-type "text/html; charset=utf-8" \
    --exclude "*" \
    --include "*.html"

# Re-sync non-HTML assets without the forced content-type
aws s3 sync "${OUTPUT_DIR}/" "s3://${BUCKET}/" \
    --endpoint-url "${ENDPOINT}" \
    --profile "${PROFILE}" \
    --delete \
    --cache-control "public, max-age=86400" \
    --exclude "*.html"

echo "Done. Site live at: https://${BUCKET}.s3-website.${REGION}.scaleway.com"
