defmodule OpenSbc.Profiles.Application.ShowSandboxProfiles do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Profiles.Application.SandboxProfileRepository

  @type result :: %{
          listed: [SandboxProfileRepository.listed_entry()],
          choices: [SandboxProfileRepository.choice()]
        }

  @spec call(Viewer.t()) :: {:ok, result()}
  def call(%Viewer{} = viewer) do
    repository = SandboxProfileRepository.impl()

    {:ok,
     %{
       listed: repository.listed_entries(viewer.id),
       choices: repository.addable_sandboxes(viewer.id)
     }}
  end
end
