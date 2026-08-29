# Mermaid render race

```mermaid
%% RACE_TOKEN
flowchart LR
  A[Editor event] --> B[Mermaid CLI]
  B --> C[PNG cache]
  C --> D[Terminal image]
  D --> E[Visible diagram]
```

The token changes before each render event so every request misses the cache.
