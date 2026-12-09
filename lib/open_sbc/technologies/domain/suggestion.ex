defmodule OpenSbc.Technologies.Domain.Suggestion do
  @moduledoc false

  @enforce_keys [:id, :status, :username]
  defstruct [
    :id,
    :technology_name,
    :technology_slug,
    :proposed_name,
    :category_name,
    :note,
    :status,
    :username,
    :suggested_at,
    vote_count: 0,
    viewer_voted: false
  ]

  @type t :: %__MODULE__{
          id: pos_integer(),
          technology_name: String.t() | nil,
          technology_slug: String.t() | nil,
          proposed_name: String.t() | nil,
          category_name: String.t() | nil,
          note: String.t() | nil,
          status: String.t(),
          username: String.t(),
          suggested_at: DateTime.t() | nil,
          vote_count: non_neg_integer(),
          viewer_voted: boolean()
        }

  @spec pending?(t()) :: boolean()
  def pending?(%__MODULE__{status: status}), do: status == "pending"
end
