defmodule OpenSbc.Directory.Domain.Listings.Claim do
  @moduledoc false

  @statuses %{"pending" => :pending, "approved" => :approved, "rejected" => :rejected}

  @enforce_keys [:id, :sandbox_slug, :sandbox_name, :status]
  defstruct [:id, :sandbox_slug, :sandbox_name, :message, :status, :submitted_at, :reviewed_at]

  @type status :: :pending | :approved | :rejected

  @type t :: %__MODULE__{
          id: pos_integer(),
          sandbox_slug: String.t(),
          sandbox_name: String.t(),
          message: String.t() | nil,
          status: status(),
          submitted_at: DateTime.t() | nil,
          reviewed_at: DateTime.t() | nil
        }

  @spec status_from_string(String.t()) :: status()
  def status_from_string(value), do: Map.get(@statuses, value, :pending)
end
