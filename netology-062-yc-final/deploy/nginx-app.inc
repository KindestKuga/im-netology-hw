location ~ ^/(|healthz|readyz)$ {
    limit_req zone=request_writes burst=6 nodelay;
    limit_req_status 429;
    resolver 127.0.0.11 valid=5s ipv6=off;
    set $app_upstream web:5000;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $remote_addr;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_pass http://$app_upstream;
}

location / { return 404; }
