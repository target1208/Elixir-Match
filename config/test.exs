import Config

config :queue_of_matchmaking, QueueOfMatchmakingWeb.Endpoint,
  http: [port: 4002],
  server: false

config :logger, level: :warning

