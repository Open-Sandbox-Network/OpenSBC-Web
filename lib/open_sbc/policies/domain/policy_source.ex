defmodule OpenSbc.Policies.Domain.PolicySource do
  @moduledoc false

  alias OpenSbc.Policies.Domain.PolicyKind

  @enforce_keys [:sandbox_id, :kind]
  defstruct [
    :id,
    :sandbox_id,
    :kind,
    :url,
    :last_checked_at,
    :last_changed_at,
    manual: false,
    status: :pending
  ]

  @type status :: :pending | :found | :not_found

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          sandbox_id: pos_integer(),
          kind: PolicyKind.t(),
          url: String.t() | nil,
          manual: boolean(),
          status: status(),
          last_checked_at: DateTime.t() | nil,
          last_changed_at: DateTime.t() | nil
        }

  @spec new(pos_integer(), PolicyKind.t()) :: t()
  def new(sandbox_id, kind), do: %__MODULE__{sandbox_id: sandbox_id, kind: kind}
end
