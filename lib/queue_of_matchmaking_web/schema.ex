defmodule QueueOfMatchmakingWeb.Schema do
  use Absinthe.Schema

  object :user_info do
    field :user_id, non_null(:string)
    field :user_rank, non_null(:integer)
  end

  object :match_payload do
    field :users, non_null(list_of(non_null(:user_info)))
  end

  object :request_response do
    field :ok, non_null(:boolean)
    field :error, :string
  end

  query do
    field :dummy, :string do
      resolve fn _, _ -> {:ok, "Query endpoint"} end
    end
  end

  mutation do
    field :add_request, non_null(:request_response) do
      arg :user_id, non_null(:string)
      arg :rank, non_null(:integer)

      resolve &QueueOfMatchmakingWeb.Resolvers.add_request/2
    end
  end

  subscription do
    field :match_found, :match_payload do
      arg :user_id, non_null(:string)

      config fn args, _ ->
        {:ok, topic: "match:#{args.user_id}"}
      end
    end
  end
end


