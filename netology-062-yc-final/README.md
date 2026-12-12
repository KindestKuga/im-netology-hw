# Deploy a Docker app on Yandex Cloud

[Русская версия](README.ru.md) · [Deployment guide](docs/deploy.md)

This is a starting point for a small web app on Yandex Cloud. Docker Compose runs Nginx and FastAPI on one VM, with the data in a private Managed MySQL database. Terraform creates the network, VM, database and registry.

Start with Standalone if a VM outage is acceptable. Cluster is an alternative for running across three zones; it has not been deployed in Yandex Cloud.

## Architecture

### Standalone · deployed

```mermaid
%%{init: {"flowchart": {"curve": "stepBefore", "rankSpacing": 22, "nodeSpacing": 16}}}%%
flowchart LR
    Client[Client] --> Ingress
    subgraph VM[Ubuntu VM · Docker Compose]
        Ingress[Nginx] --> App[FastAPI]
    end
    App --> DB[(Private MySQL)]
```

Only Nginx publishes ports 80 and 443; it passes requests to FastAPI over the Compose network. FastAPI connects to MySQL over TLS in a private subnet. A VM outage takes both containers offline. The VM pulls the exact image digest from Cloud Registry and reads the selected password version from Lockbox.

![Docker Compose services on the VM: Nginx publishes 80 and 443; FastAPI has no host port](docs/screenshots/compose-ingress.png)

### Cluster · Swarm reference layout

```mermaid
%%{init: {"flowchart": {"curve": "stepBefore", "rankSpacing": 20, "nodeSpacing": 16}}}%%
flowchart LR
    NLB[Public TCP NLB] --> A
    NLB --> B
    NLB --> C
    subgraph Swarm[Private Swarm · 2 of 3 managers for quorum]
        A[Zone 1 · Nginx] --> Web
        B[Zone 2 · Nginx] --> Web
        C[Zone 3 · Nginx] --> Web
        Web[FastAPI service<br/>1 replica per manager]
    end
    Web --> DB[(Private MySQL<br/>read-write endpoint)]
```

Each zone has a separate manager VM. The NLB checks `/readyz` over HTTP and routes traffic to healthy targets. Nginx terminates TLS and can reach a FastAPI replica on another manager through the overlay network. Swarm needs two managers for quorum. MySQL writer selection is separate: the app uses the managed read-write endpoint over TLS. Validate cloud failover and backup restore before relying on this layout for availability.

## Start here

Try it locally with Docker Compose. From this project directory, [prepare the local password files](docs/deploy.md#prepare-local-files), then run:

```bash
docker compose -p netology-062-local --env-file env.local.sample \
  -f compose.yaml -f compose.local.yaml up -d --build --wait
curl -fsS http://127.0.0.1:18080/readyz
```

Open [localhost:18080/demo](http://127.0.0.1:18080/demo) to see the Nginx page. `/readyz` checks that the app can read from MySQL. This run doesn't create cloud resources. See the [local smoke test and cleanup](docs/deploy.md#run-and-check-the-stack) when you're done.

For a cloud VM, follow the [Standalone guide](docs/deploy.md#deploy-standalone). Push the image to Cloud Registry, then pin the VM to that exact build. The guide shows how to use the digest, the `sha256:…` fingerprint of the image, instead of a tag that can move. If you add CI/CD, start with the build and smoke test and pass that same digest to deployment.

Use the [Cluster notes](docs/deploy.md#cluster) only if you need to explore Swarm. Start with a separate folder, backend and budget.

## What to change for your app

| Need | Where to start |
| --- | --- |
| Availability zones, sizing, backup window | [Standalone inputs](terraform/environments/standalone/lab.tfvars.example) or [Cluster inputs](terraform/environments/cluster/lab.tfvars.example) |
| App image, health checks, database schema | [Dockerfile](Dockerfile), [Compose](compose.yaml) and [schema](db/init.sql) |
| Pick the bucket for this Terraform root | [Backend file template](terraform/backend.local.hcl.example) and [when to use it](docs/deploy.md#2-plan-and-provision-the-workload) |
| Reuse a piece of infrastructure | [Using the Terraform modules in your own project](docs/deploy.md#reuse-the-terraform-modules) |
| Update a release, rotate credentials or stop the lab | [Operations](docs/deploy.md#operate-the-deployment) and [TLS guide](docs/tls.md) |

In Standalone, the web and database zones can change independently. Logical Terraform keys stay the same when zone names change, but moving a resource can still replace it. Check the plan before touching an existing deployment.

## Working on the same deployment

Bootstrap once per environment. Teammates use the existing backend and Lockbox version; they do not create a new bucket just to run a plan. Review resource changes in Git, let state locking serialize writes, and keep raw plans and state out of Git. To roll back an app release, keep the previous digest. An image rollback does not undo a schema or password change.

The [original course sample and its MIT notice](source/) are separate from the [adapted app](app/), Terraform modules and deployment scripts.
