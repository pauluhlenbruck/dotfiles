#!/bin/sh
# Run inside a TypeScript project (bun init first).
# typescript is pinned to 6.x: TypeScript 7 (native port) has no JS compiler API,
# which typescript-eslint requires. Lift the pin once typescript-eslint supports 7.
bun add -d "typescript@~6" eslint @eslint/js typescript-eslint \
  eslint-plugin-unicorn eslint-plugin-sonarjs eslint-config-prettier prettier
