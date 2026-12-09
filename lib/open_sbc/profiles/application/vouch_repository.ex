defmodule OpenSbc.Profiles.Application.VouchRepository do
  @moduledoc false

  @type voucher :: %{
          username: String.t(),
          display_name: String.t() | nil,
          avatar_file: String.t() | nil,
          vouched_at: DateTime.t()
        }

  @callback count(vouched_id :: pos_integer()) :: non_neg_integer()
  @callback vouchers(vouched_id :: pos_integer(), limit :: pos_integer()) :: [voucher()]
  @callback exists?(voucher_id :: pos_integer(), vouched_id :: pos_integer()) :: boolean()
  @callback given_since(voucher_id :: pos_integer(), since :: DateTime.t()) :: non_neg_integer()
  @callback add(voucher_id :: pos_integer(), vouched_id :: pos_integer()) :: :ok
  @callback remove(voucher_id :: pos_integer(), vouched_id :: pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
