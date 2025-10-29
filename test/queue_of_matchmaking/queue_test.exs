defmodule QueueOfMatchmaking.QueueTest do
  use ExUnit.Case
  alias QueueOfMatchmaking.Queue

  setup do
    case Process.whereis(QueueOfMatchmaking.Supervisor) do
      nil ->
        start_supervised!({Phoenix.PubSub, name: QueueOfMatchmaking.PubSub})
        start_supervised!(Queue)
      
      _pid ->
        :ok = Supervisor.terminate_child(QueueOfMatchmaking.Supervisor, Queue)
        {:ok, _pid} = Supervisor.restart_child(QueueOfMatchmaking.Supervisor, Queue)
    end
    
    :ok
  end

  describe "queueing behavior" do
    test "adds a single request to queue" do
      assert {:ok, _} = Queue.add_request("Player1", 1500)
      state = Queue.get_state()
      assert length(state.queue) == 1
      assert hd(state.queue).user_id == "Player1"
      assert hd(state.queue).rank == 1500
    end

    test "validates user_id is non-empty string" do
      assert {:error, "User ID must be a non-empty string"} = Queue.add_request("", 1500)
      assert {:error, "User ID must be a non-empty string"} = Queue.add_request("   ", 1500)
    end

    test "validates rank is non-negative integer" do
      assert {:error, "Rank must be a non-negative integer"} = Queue.add_request("Player1", -1)
      assert {:error, "Rank must be a non-negative integer"} = Queue.add_request("Player1", -100)
    end

    test "accepts rank of zero" do
      assert {:ok, _} = Queue.add_request("Player1", 0)
    end

    test "prevents duplicate user_id in queue" do
      assert {:ok, _} = Queue.add_request("Player1", 1500)
      assert {:error, "User is already in the queue"} = Queue.add_request("Player1", 1600)
    end

    test "allows different users with same rank" do
      assert {:ok, _} = Queue.add_request("Player1", 1500)
      assert {:ok, _} = Queue.add_request("Player2", 1500)
    end
  end

  describe "matching behavior" do
    test "matches two users with exact same rank" do
      assert {:ok, _} = Queue.add_request("Player1", 1500)
      assert {:ok, _} = Queue.add_request("Player2", 1500)
      
      state = Queue.get_state()
      assert length(state.queue) == 0
      assert length(state.matched_pairs) == 1
    end

    test "matches two users with closest rank difference" do
      assert {:ok, _} = Queue.add_request("Player1", 1500)
      assert {:ok, _} = Queue.add_request("Player2", 1520)
      
      state = Queue.get_state()
      assert length(state.queue) == 0
      assert length(state.matched_pairs) == 1
    end

    test "matches closest pair when multiple users in queue" do
      assert {:ok, _} = Queue.add_request("Player1", 1500)
      assert {:ok, _} = Queue.add_request("Player2", 1600)
      
      state_after_two = Queue.get_state()
      assert length(state_after_two.queue) == 0
      assert length(state_after_two.matched_pairs) == 1
      
      assert {:ok, _} = Queue.add_request("Player3", 1510)
      assert {:ok, _} = Queue.add_request("Player4", 1515)
      
      state = Queue.get_state()
      assert length(state.queue) == 0
      assert length(state.matched_pairs) == 2
      
      second_match = hd(state.matched_pairs)
      user_ids = Enum.map(second_match, & &1.user_id) |> Enum.sort()
      assert user_ids == ["Player3", "Player4"]
    end

    test "does not match when only one user in queue" do
      assert {:ok, _} = Queue.add_request("Player1", 1500)
      
      state = Queue.get_state()
      assert length(state.queue) == 1
      assert length(state.matched_pairs) == 0
    end

    test "handles multiple matches sequentially" do
      assert {:ok, _} = Queue.add_request("Player1", 1500)
      assert {:ok, _} = Queue.add_request("Player2", 1505)
      
      state = Queue.get_state()
      assert length(state.matched_pairs) == 1
      
      assert {:ok, _} = Queue.add_request("Player3", 1600)
      assert {:ok, _} = Queue.add_request("Player4", 1610)
      
      state = Queue.get_state()
      assert length(state.matched_pairs) == 2
    end

    test "matches with large rank differences when necessary" do
      assert {:ok, _} = Queue.add_request("Player1", 1000)
      assert {:ok, _} = Queue.add_request("Player2", 2000)
      
      state = Queue.get_state()
      assert length(state.queue) == 0
      assert length(state.matched_pairs) == 1
    end
  end

  describe "concurrent request handling" do
    test "handles multiple concurrent requests correctly" do
      tasks = for i <- 1..10 do
        Task.async(fn ->
          Queue.add_request("Player#{i}", 1500 + i * 10)
        end)
      end

      results = Task.await_many(tasks)
      assert Enum.all?(results, fn result -> 
        match?({:ok, _}, result)
      end)

      state = Queue.get_state()
      total_users = length(state.queue) + length(state.matched_pairs) * 2
      assert total_users == 10
    end
  end
end


