### RESOURCE: host resources

- **Rule RESOURCE-1.** Tear down everything you start: VMs, containers,
  daemons, background jobs. Record each one's PID, name or label when you
  start it, and tear down exactly that one. The user or another agent may
  run the same program at the same time, so NEVER kill processes by a broad
  name pattern.
- **Rule RESOURCE-2.** While you write bulk data, watch the available memory
  (without reclaimable cache, such as MemAvailable on Linux) and the
  filesystem you write to. When either reaches 90% use, stop writing and
  free space you created. Prefer a memory-backed filesystem such as tmpfs
  for disposable task data, including data from isolated temporary tests.
  Use the operating system's temporary directory if memory-backed storage
  is unavailable or lacks space.
- **Rule RESOURCE-3.** Before a CPU-heavy job, tell the user that it starts and
  roughly how long it takes. Then start it without waiting for an answer.
- **Rule RESOURCE-4.** When the user says stop, stop calling tools and answer in
  text.

