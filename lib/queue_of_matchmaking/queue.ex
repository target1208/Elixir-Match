defmodule QueueOfMatchmaking.Queue do
  use GenServer
  require Logger

  defmodule State do
    defstruct queue: [], matched_pairs: []
  end

  defmodule Request do
    defstruct [:user_id, :rank]
  end

  def start_link(_) do
    GenServer.start_link(__MODULE__, %State{}, name: __MODULE__)
  end

  def add_request(user_id, rank) do
    GenServer.call(__MODULE__, {:add_request, user_id, rank})
  end

  def get_state do
    GenServer.call(__MODULE__, :get_state)
  end

  @impl true
  def init(state) do
    {:ok, state}
  end

  @impl true
  def handle_call({:add_request, user_id, rank}, _from, state) do
    cond do
      !is_binary(user_id) or String.trim(user_id) == "" ->
        {:reply, {:error, "User ID must be a non-empty string"}, state}

      !is_integer(rank) or rank < 0 ->
        {:reply, {:error, "Rank must be a non-negative integer"}, state}

      user_in_queue?(state.queue, user_id) ->
        {:reply, {:error, "User is already in the queue"}, state}

      true ->
        new_request = %Request{user_id: user_id, rank: rank}
        new_queue = [new_request | state.queue]
        new_state = %{state | queue: new_queue}
        
        case try_match(new_state) do
          {:match_found, matched_state} ->
            {:reply, {:ok, "Request added and matched"}, matched_state}
          
          {:no_match, updated_state} ->
            {:reply, {:ok, "Request added to queue"}, updated_state}
        end
    end
  end

  @impl true
  def handle_call(:get_state, _from, state) do
    {:reply, state, state}
  end

  defp user_in_queue?(queue, user_id) do
    Enum.any?(queue, fn request -> request.user_id == user_id end)
  end

  defp try_match(%State{queue: queue} = state) when length(queue) < 2 do
    {:no_match, state}
  end

  defp try_match(%State{queue: queue} = state) do
    case find_best_match(queue) do
      {req1, req2} ->
        new_queue = remove_requests(queue, [req1.user_id, req2.user_id])
        new_matched_pairs = [[req1, req2] | state.matched_pairs]
        new_state = %{state | queue: new_queue, matched_pairs: new_matched_pairs}
        
        notify_match(req1, req2)
        
        {:match_found, new_state}
      
      nil ->
        {:no_match, state}
    end
  end

  defp find_best_match([]), do: nil
  defp find_best_match([_]), do: nil
  defp find_best_match(queue) do
    queue
    |> Enum.with_index()
    |> Enum.flat_map(fn {req1, idx1} ->
      queue
      |> Enum.drop(idx1 + 1)
      |> Enum.map(fn req2 ->
        {req1, req2, abs(req1.rank - req2.rank)}
      end)
    end)
    |> Enum.min_by(fn {_, _, diff} -> diff end, fn -> nil end)
    |> case do
      {req1, req2, _diff} -> {req1, req2}
      nil -> nil
    end
  end

  defp remove_requests(queue, user_ids) do
    Enum.reject(queue, fn req -> req.user_id in user_ids end)
  end

  defp notify_match(req1, req2) do
    match_data = %{
      users: [
        %{user_id: req1.user_id, user_rank: req1.rank},
        %{user_id: req2.user_id, user_rank: req2.rank}
      ]
    }

    if endpoint_running?() do
      Absinthe.Subscription.publish(
        QueueOfMatchmakingWeb.Endpoint,
        match_data,
        match_found: "match:#{req1.user_id}"
      )

      Absinthe.Subscription.publish(
        QueueOfMatchmakingWeb.Endpoint,
        match_data,
        match_found: "match:#{req2.user_id}"
      )
    end
  end

  defp endpoint_running?() do
    Process.whereis(QueueOfMatchmakingWeb.Endpoint) != nil
  end
end


