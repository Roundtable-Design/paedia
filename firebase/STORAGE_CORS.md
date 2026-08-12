# Firebase Storage CORS

Web uploads and downloads use `XMLHttpRequest` against the underlying GCS bucket. The bucket must allow your web origins via CORS or browsers block the request (symptom: profile photo upload toast but no image, console CORS errors on `firebasestorage.googleapis.com`).

**Project:** `paedia-fqv6h9`  
**Buckets:** `paedia-fqv6h9.firebasestorage.app`, `paedia-fqv6h9.appspot.com`

## Apply / update

Requires Google Cloud credentials with `storage.buckets.update` (Application Default Credentials or `gcloud auth login`).

```bash
cd firebase
export CLOUDSDK_AUTH_ACCESS_TOKEN="$(gcloud auth application-default print-access-token)"
gcloud storage buckets update gs://paedia-fqv6h9.firebasestorage.app --cors-file=storage-cors.json
gcloud storage buckets update gs://paedia-fqv6h9.appspot.com --cors-file=storage-cors.json
```

Verify:

```bash
gcloud storage buckets describe gs://paedia-fqv6h9.firebasestorage.app --format="json(cors_config)"
```

## When to edit `storage-cors.json`

Add a new `origin` when deploying the web app to a new hostname (e.g. another Vercel preview domain or custom subdomain).

CORS is bucket-level infrastructure — not deployed via `firebase deploy`. Commit changes to `storage-cors.json` and re-run the commands above.
