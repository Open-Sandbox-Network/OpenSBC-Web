defmodule OpenSbc.Site.Domain.Banner do
  @moduledoc false

  @levels ~w(info warning critical)

  @enforce_keys [:id, :message, :level]
  defstruct [:id, :message, :level, :link_url, :link_label, active: false]

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          message: String.t(),
          level: String.t(),
          link_url: String.t() | nil,
          link_label: String.t() | nil,
          active: boolean()
        }

  def levels, do: @levels
end
