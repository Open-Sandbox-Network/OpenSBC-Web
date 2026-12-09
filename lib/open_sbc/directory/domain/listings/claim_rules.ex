defmodule OpenSbc.Directory.Domain.Listings.ClaimRules do
  @moduledoc false

  alias OpenSbc.Directory.Domain.Listings.ListingLimit
  alias OpenSbc.Input.Domain.Text

  @min_length 10
  @max_length 500

  @type facts :: %{
          published: boolean(),
          has_active_owner: boolean(),
          pending: boolean(),
          owned_count: non_neg_integer()
        }

  @type block :: :unpublished | :owned | :pending | :no_capacity

  @spec parse_message(map()) :: {:ok, String.t()} | {:error, {:invalid, [{:message, String.t()}]}}
  def parse_message(params) when is_map(params) do
    case Text.fetch(params, "message") do
      {:ok, raw} -> check_length(Text.text(raw))
      :error -> invalid("Enter text for your message.")
    end
  end

  @spec submit_block(facts(), integer() | nil) :: block() | nil
  def submit_block(%{published: false}, _limit), do: :unpublished
  def submit_block(%{has_active_owner: true}, _limit), do: :owned
  def submit_block(%{pending: true}, _limit), do: :pending

  def submit_block(%{owned_count: owned}, limit) do
    if ListingLimit.capacity?(limit, owned), do: nil, else: :no_capacity
  end

  @spec block_message(block()) :: String.t()
  def block_message(:unpublished), do: "This sandbox is hidden, so it cannot be claimed."
  def block_message(:owned), do: "This sandbox already has an owner."
  def block_message(:pending), do: "Your claim for this sandbox is waiting for review."

  def block_message(:no_capacity),
    do: "You reached your listing limit. Ask an administrator if you need more."

  defp check_length(message) do
    case Text.code_points(message) do
      0 -> invalid("Tell us how you are connected to this sandbox.")
      count when count < @min_length -> invalid("Write at least #{@min_length} characters.")
      count when count > @max_length -> invalid("Use #{@max_length} characters or fewer.")
      _count -> {:ok, message}
    end
  end

  defp invalid(message), do: {:error, {:invalid, [message: message]}}
end
