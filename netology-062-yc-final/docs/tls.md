# TLS for Standalone

[Deployment guide](deploy.md) · [Project overview](../README.md)

Nginx handles TLS. The [Compose overlay](../compose.tls.yaml) mounts the certificate and key into Nginx, so you can replace them without rebuilding the app image.

On the VM, use the same Compose options for tests and updates:

```bash
cd /opt/netology-final
dc=(docker compose -p netology-062 --env-file .env.cloud
  -f compose.yaml -f compose.cloud.yaml -f compose.tls.yaml)
```

## Renew a public certificate

After issuing the `netology-final` certificate and checking HTTPS, install the [Certbot hook](../deploy/certbot-reload.sh) on the VM. Rehearse renewal against the staging CA:

```bash
sudo install -D -o root -g root -m 0755 deploy/certbot-reload.sh \
  /etc/letsencrypt/renewal-hooks/deploy/netology-062
systemctl list-timers certbot.timer --no-pager
sudo certbot renew --cert-name netology-final --dry-run --run-deploy-hooks
```

Nginx won't pick up a new certificate just because Certbot updated the files. The hook checks the config and reloads Nginx without recreating the container. A dry run leaves the production certificate in place. Check the name and expiry from a client with TLS verification on.

## Replace the pair with an internal certificate

Request a certificate with a SAN for the name clients will use. Keep internal ingress on the private network; using an internal CA does not restrict who can reach the proxy.

Put `fullchain.pem` and its matching `privkey.pem` in a new root-owned directory such as `/opt/netology-final/runtime/tls/internal-01`. Use mode 0700 for the directory and 0600 for the key. Never copy the CA signing key there. Point both mounts at the same directory in `.env.cloud`; this pair has no Certbot archive links.

```dotenv
TLS_LIVE_DIR=./runtime/tls/internal-01
TLS_ARCHIVE_DIR=./runtime/tls/internal-01
```

Keep the previous paths for rollback. On the VM, test the pair and replace only the proxy:

```bash
sudo "${dc[@]}" run --rm --no-deps --pull never proxy nginx -t
sudo "${dc[@]}" up -d --no-deps --pull never --wait proxy
```

From the client, verify with `curl --cacert internal-ca.crt https://demo.internal/readyz`, using the trusted CA and your service name. For a self-signed certificate, trust the public certificate, not its private key. To rotate, switch to a fresh directory; to roll back, restore the previous paths and apply Compose again. Certbot does not manage this pair.

## Trust a private registry

Registry trust is separate from the certificate served by Nginx. With Docker Engine on Linux, put the public CA certificate at `/etc/docker/certs.d/<registry:port>/ca.crt` on each host that pulls images. If the registry uses the default port without an explicit port in the image name, use just the hostname for the directory. Verify with `docker pull`; do not use `insecure-registries`.

That CA is for Docker Engine, not the app. The app already mounts its MySQL CA from `DB_CA_FILE`. For another internal dependency, mount its CA through Compose and configure the client; don't edit running containers.
