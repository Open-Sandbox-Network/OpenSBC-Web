defmodule OpenSbc.Profiles.Application.SandboxProfileRepository do
  @moduledoc false

  alias OpenSbc.Profiles.Domain.SandboxProfile

  @type sandbox :: %{
          id: pos_integer(),
          slug: String.t(),
          name: String.t(),
          icon_file: String.t() | nil,
          published: boolean()
        }

  @type listed_entry :: %{sandbox: sandbox(), entry: SandboxProfile.t()}
  @type choice :: %{id: pos_integer(), name: String.t()}

  @callback listed_entries(user_id :: pos_integer()) :: [listed_entry()]
  @callback addable_sandboxes(user_id :: pos_integer()) :: [choice()]
  @callback published_sandbox(sandbox_id :: pos_integer()) ::
              {:ok, choice()} | {:error, :not_found}
  @callback entry_exists?(user_id :: pos_integer(), sandbox_id :: pos_integer()) :: boolean()
  @callback apply_changes(user_id :: pos_integer(), [SandboxProfile.change()]) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
