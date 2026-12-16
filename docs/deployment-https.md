# HTTPS deployment on EC2

This setup terminates public TLS in Nginx running on the EC2 host. The app containers continue using HTTP on the private Docker network; the frontend container is published only on the host loopback interface.

## Prerequisites

- A domain name (for example, `app.example.com`) with an A record pointing to the instance's stable public/Elastic IP.
- In the EC2 security group, allow inbound TCP ports 80 and 443. Remove public inbound rules for ports 8081 and 8090.
- Docker Compose is installed and the project is running.

## Publish the application locally

The Compose configuration binds the frontend to `127.0.0.1:8090` and no longer publishes the backend's port 8081. Recreate the services so Docker applies the new bindings:

```bash
docker compose up -d --build rmrf-trader-app rmrf-frontend
```

Check that the frontend responds locally on the instance:

```bash
curl -I http://127.0.0.1:8090/
```

## Install host Nginx and Certbot (Amazon Linux 2023)

```bash
sudo dnf install -y nginx certbot python3-certbot-nginx
sudo systemctl enable --now nginx
```

Create `/etc/nginx/conf.d/nasduq.conf` with an HTTP virtual host. Replace `app.example.com` with the actual domain:

```nginx
server {
    listen 80;
    server_name app.example.com;

    location / {
        proxy_pass http://127.0.0.1:8090;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

Validate and reload Nginx, then request the certificate and have Certbot configure HTTPS and redirect HTTP to HTTPS:

```bash
sudo nginx -t
sudo systemctl reload nginx
sudo certbot --nginx -d app.example.com --redirect
```

Certbot obtains and installs the certificate, then updates the Nginx virtual host. Certificates and private keys remain on the host in `/etc/letsencrypt`; do not copy them into the repository or container image.

## Verify renewal

Certbot's system timer should handle renewal. Confirm renewal works with a dry run:

```bash
sudo certbot renew --dry-run
```

The frontend Nginx configuration passes the host proxy's `X-Forwarded-Proto` value to the auth and backend services. The host Nginx must therefore set that header to `$scheme` as shown above.
