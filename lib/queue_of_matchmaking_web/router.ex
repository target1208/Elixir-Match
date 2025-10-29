defmodule QueueOfMatchmakingWeb.Router do
  use Plug.Router

  plug :match
  plug :dispatch

  forward "/api",
    to: Absinthe.Plug,
    init_opts: [schema: QueueOfMatchmakingWeb.Schema]

  forward "/graphiql",
    to: Absinthe.Plug.GraphiQL,
    init_opts: [
      schema: QueueOfMatchmakingWeb.Schema,
      interface: :playground,
      socket: QueueOfMatchmakingWeb.Socket
    ]

  match _ do
    send_resp(conn, 404, "Not found")
  end
end


