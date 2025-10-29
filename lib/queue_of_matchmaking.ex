defmodule QueueOfMatchmaking do
  @moduledoc """
  Main module for the Matchmaking Queue application.
  Provides functions to interact with the matchmaking queue.
  """

  alias QueueOfMatchmaking.Queue

  def add_request(user_id, rank) do
    Queue.add_request(user_id, rank)
  end

  def get_queue_state do
    Queue.get_state()
  end
end


