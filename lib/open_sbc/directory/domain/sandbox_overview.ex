defmodule OpenSbc.Directory.Domain.SandboxOverview do
  @moduledoc false

  defstruct screenshots: [],
            source_links: [],
            owner: nil,
            can_manage_source_links: false,
            can_claim: false

  @type screenshot :: %{
          id: pos_integer(),
          file: String.t(),
          original_file: String.t(),
          caption: String.t() | nil,
          width: pos_integer() | nil,
          height: pos_integer() | nil
        }

  @type source_link :: %{
          id: pos_integer(),
          url: String.t(),
          host: String.t(),
          forge: String.t(),
          handle: String.t(),
          repo: String.t() | nil,
          label: String.t() | nil
        }

  @type member :: %{
          username: String.t(),
          display_name: String.t() | nil,
          avatar_file: String.t() | nil
        }

  @type t :: %__MODULE__{
          screenshots: [screenshot()],
          source_links: [source_link()],
          owner: member() | nil,
          can_manage_source_links: boolean(),
          can_claim: boolean()
        }
end
