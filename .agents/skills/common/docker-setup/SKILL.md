---
name: docker-setup
description: Rules for backend containerization environment
metadata:
  triggers:
    keywords:
      - 'Docker'
      - 'containerization'
      - 'backend'
---

Whenever modifying backend code, always consider that the application runs inside a Docker container while the host machine is Windows. Ensure any commands, file paths, or tests are compatible with this Dockerized environment.
