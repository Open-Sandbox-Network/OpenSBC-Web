defmodule OpenSbc.Community.Application.AuthorisePosting do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Domain.SandboxAuthority
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary

  @spec call(String.t() | pos_integer(), Viewer.t() | nil) ::
          {:ok, SandboxSummary.t()} | {:error, :not_found | :forbidden}
  def call(slug_or_id, viewer) do
    with {:ok, viewer} <- SandboxAuthority.signed_in(viewer),
         {:ok, sandbox} <- FetchSandboxSummary.call(slug_or_id, viewer),
         :ok <- SandboxAuthority.authorise_publishing(sandbox) do
      {:ok, sandbox}
    end
  end
end
