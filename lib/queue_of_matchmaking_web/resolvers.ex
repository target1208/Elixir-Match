defmodule QueueOfMatchmakingWeb.Resolvers do
  def add_request(%{user_id: user_id, rank: rank}, _resolution) do
    case QueueOfMatchmaking.add_request(user_id, rank) do
      {:ok, _message} ->
        {:ok, %{ok: true, error: nil}}
      
      {:error, reason} ->
        {:ok, %{ok: false, error: reason}}
    end
  end
end


