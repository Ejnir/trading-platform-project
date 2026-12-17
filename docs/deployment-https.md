# HTTPS deployment on EC2

This setup terminates public TLS in Nginx running on the EC2 host. The app containers continue using HTTP on the private Docker network; the frontend container is published only on the host loopback interface.

## Prerequisites

- Either a domain name pointing to the instance's stable public/Elastic IP, or the instance's public Elastic IP itself. Let’s Encrypt IP certificates require the `shortlived` profile and are valid for about 160 hours, so use a current Certbot release that supports `--ip-address` and automated renewals.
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

## Install host Nginx and Certbot

### Amazon Linux 2023

```bash
sudo dnf install -y nginx certbot python3-certbot-nginx
sudo systemctl enable --now nginx
```

### Ubuntu

For IP certificates, install the current Certbot release via Snap; Ubuntu's APT package may be too old to support IP identifiers and the `shortlived` profile:

```bash
sudo apt update
sudo apt install -y nginx snapd
sudo apt-get remove -y certbot python3-certbot-nginx
sudo snap install core
sudo snap refresh core
sudo snap install --classic certbot
sudo ln -s /snap/bin/certbot /usr/local/bin/certbot
sudo systemctl enable --now nginx
```

Removing the APT Certbot packages does not purge the Certbot account or certificate data. Confirm the new version and required options with `certbot --version` and `certbot --help all`.

Create `/etc/nginx/conf.d/nasduq.conf` with an HTTP virtual host. For a domain, replace `app.example.com` with the actual domain. For IP-only access, set `server_name` to the actual Elastic IP (for example, `server_name 52.202.157.174;`) so Nginx and Certbot can match the IP-based virtual host:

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

Validate and reload Nginx. For a domain name, Certbot can configure the Nginx HTTPS virtual host automatically:

```bash
sudo nginx -t
sudo systemctl reload nginx
sudo certbot --nginx -d app.example.com --redirect
```

If you only have an Elastic IP, the Certbot Nginx installer cannot install IP-address certificates. Obtain the certificate with the standalone authenticator instead. This briefly stops host Nginx so Certbot can bind to port 80; the hooks also stop/start Nginx for renewals. Substitute the instance's public Elastic IP:

```bash
sudo certbot certonly --standalone --ip-address 203.0.113.10 --preferred-profile shortlived --pre-hook "systemctl stop nginx" --post-hook "systemctl start nginx"
```

The address above is an example; use your actual Elastic IP. If `certbot --help all` does not list `--ip-address` and `--preferred-profile`, update Certbot using the current [Certbot installation instructions](https://certbot.eff.org/instructions) before requesting the IP certificate. After issuance, add a TLS server block to `/etc/nginx/conf.d/nasduq.conf` using the certificate and key paths shown by `sudo certbot certificates`. Keep the HTTP server on port 80 for ACME renewal; standalone renewal temporarily stops Nginx and uses port 80 itself. Finally run `sudo nginx -t && sudo systemctl reload nginx` and verify renewal with `sudo certbot renew --dry-run`.

For example, replace the HTTP-only virtual host with both of these server blocks (substitute your actual Elastic IP):

```nginx
server {
    listen 80;
    server_name 203.0.113.10;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl;
    server_name 203.0.113.10;

    ssl_certificate /etc/letsencrypt/live/203.0.113.10/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/203.0.113.10/privkey.pem;

    location / {
        proxy_pass http://127.0.0.1:8090;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https;
    }
}
```

Certbot stores certificates and private keys under `/etc/letsencrypt`; do not copy them into the repository or container image. For IP certificates, Certbot obtains the certificate but you must configure the Nginx TLS server block yourself.

## Verify renewal

Certbot's system timer should handle renewal. Confirm renewal works with a dry run:

```bash
sudo certbot renew --dry-run
```

The frontend Nginx configuration passes the host proxy's `X-Forwarded-Proto` value to the auth and backend services. The host Nginx must therefore set that header to `$scheme` as shown above.
