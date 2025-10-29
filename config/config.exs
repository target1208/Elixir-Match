import Config

config :queue_of_matchmaking, QueueOfMatchmakingWeb.Endpoint,
  url: [host: "localhost"],
  render_errors: [view: QueueOfMatchmakingWeb.ErrorView, accepts: ~w(json)],
  pubsub_server: QueueOfMatchmaking.PubSub,
  http: [port: 4000],
  server: true,
  secret_key_base: String.duplicate("abcdefghijklmnopqrstuvwxyz012345", 2)

config :phoenix, :json_library, Jason

import_config "#{config_env()}.exs"


