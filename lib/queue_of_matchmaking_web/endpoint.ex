defmodule QueueOfMatchmakingWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :queue_of_matchmaking
  use Absinthe.Phoenix.Endpoint

  socket "/socket", QueueOfMatchmakingWeb.Socket,
    websocket: true,
    longpoll: false

  plug Plug.RequestId
  plug Plug.Logger

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json, Absinthe.Plug.Parser],
    pass: ["*/*"],
    json_decoder: Jason

  plug QueueOfMatchmakingWeb.Router
end


