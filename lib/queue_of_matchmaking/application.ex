defmodule QueueOfMatchmaking.Application do
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      {Phoenix.PubSub, name: QueueOfMatchmaking.PubSub},
      QueueOfMatchmaking.Queue,
      QueueOfMatchmakingWeb.Endpoint,
      {Absinthe.Subscription, QueueOfMatchmakingWeb.Endpoint}
    ]

    opts = [strategy: :one_for_one, name: QueueOfMatchmaking.Supervisor]
    Supervisor.start_link(children, opts)
  end
end

