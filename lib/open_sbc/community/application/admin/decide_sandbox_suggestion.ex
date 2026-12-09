defmodule OpenSbc.Community.Application.Admin.DecideSandboxSuggestion do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Community.Application.Admin.AdminSuggestionRepository
  alias OpenSbc.Site.Domain.Admin.Input

  @spec call(Viewer.t() | nil, term(), term()) ::
          {:ok, String.t()}
          | {:error, :forbidden | :not_found | {:invalid, [{atom(), String.t()}]}}
  def call(viewer, id, decision) do
    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, status} <- status(decision) do
      now = DateTime.utc_now(:second)

      case AdminSuggestionRepository.impl().decide(id, status, viewer.id, now) do
        :ok ->
          {:ok, status}

        {:error, :not_pending} ->
          {:error, {:invalid, [base: "This suggestion has already been reviewed."]}}

        {:error, :not_found} ->
          {:error, :not_found}
      end
    end
  end

  defp status(decision) when decision in ["approved", "declined"], do: {:ok, decision}

  defp status(_decision),
    do: {:error, {:invalid, [decision: "Choose to approve or decline the suggestion."]}}
end
