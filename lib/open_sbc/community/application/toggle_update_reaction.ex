defmodule OpenSbc.Community.Application.ToggleUpdateReaction do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.{ReactionRepository, UpdateRepository}
  alias OpenSbc.Community.Domain.{Reaction, RecordId, SandboxAuthority, Update}
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Protection.Application.CheckRate

  @rate_limit 120
  @rate_window_seconds 600

  @spec call(term(), Viewer.t() | nil, term()) ::
          {:ok, %{sandbox_slug: String.t(), update_id: pos_integer()}}
          | {:error, :not_found | :forbidden | :rate_limited | {:invalid, list()}}
  def call(update_id, viewer, reaction) do
    with {:ok, viewer} <- SandboxAuthority.signed_in(viewer),
         {:ok, id} <- RecordId.parse(update_id),
         :ok <- known_reaction(reaction),
         {:ok, update} <- UpdateRepository.impl().fetch(id),
         {:ok, sandbox} <- FetchSandboxSummary.call(update.sandbox_id, viewer),
         :ok <- published(update),
         :ok <- CheckRate.call("update-reaction", viewer.id, @rate_limit, @rate_window_seconds),
         :ok <- ReactionRepository.impl().toggle(id, viewer.id, reaction) do
      {:ok, %{sandbox_slug: sandbox.slug, update_id: id}}
    end
  end

  defp known_reaction(reaction) do
    if Reaction.valid?(reaction),
      do: :ok,
      else: {:error, {:invalid, [reaction: "Choose one of the listed reactions."]}}
  end

  defp published(update) do
    if Update.published?(update), do: :ok, else: {:error, :not_found}
  end
end
