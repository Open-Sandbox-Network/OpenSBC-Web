defmodule OpenSbc.Policies.Domain.PolicyVersion do
  @moduledoc false

  alias OpenSbc.Policies.Domain.PolicyKind

  @max_characters 200_000

  @enforce_keys [:source_id, :sandbox_id, :kind, :url, :text, :digest, :captured_at]
  defstruct [:id, :source_id, :sandbox_id, :kind, :url, :text, :digest, :captured_at]

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          source_id: pos_integer(),
          sandbox_id: pos_integer(),
          kind: PolicyKind.t(),
          url: String.t(),
          text: String.t(),
          digest: String.t(),
          captured_at: DateTime.t()
        }

  @spec clip(String.t()) :: String.t()
  def clip(text), do: String.slice(text, 0, @max_characters)
end
