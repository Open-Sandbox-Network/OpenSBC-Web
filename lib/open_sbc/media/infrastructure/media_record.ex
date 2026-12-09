defmodule OpenSbc.Media.Infrastructure.MediaRecord do
  @moduledoc false

  use Ecto.Schema

  @primary_key {:id, :string, autogenerate: false}
  @timestamps_opts [type: :utc_datetime, updated_at: false]

  schema "media" do
    field :original_file, :string
    field :original_type, :string
    field :original_size, :integer
    field :display_file, :string
    field :display_size, :integer
    field :width, :integer
    field :height, :integer

    timestamps()
  end
end
