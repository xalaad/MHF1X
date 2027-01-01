interface Env {
  BOARD: DurableObjectNamespace<import("./board.ts").Board>;
  LIMIT: RateLimit;
  SILENCE: string;
  LONGEST: string;
  WAIT: string;
  ADMIN_KEY?: string;
}
