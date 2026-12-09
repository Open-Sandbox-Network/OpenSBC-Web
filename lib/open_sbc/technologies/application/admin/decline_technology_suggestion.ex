defmodule OpenSbc.Technologies.Application.Admin.DeclineTechnologySuggestion do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Site.Domain.Admin.Input
  alias OpenSbc.Technologies.Application.Admin.AdminTechnologySuggestionRepository

  @reason_max 200

  @spec call(Viewer.t() | nil, term(), term()) ::
          {:ok, pos_integer()}
          | {:error, :forbidden | :not_found | {:invalid, [{atom(), String.t()}]}}
  def call(viewer, id, reason) do
    reason = Text.line(reason)

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         :ok <- check_reason(reason) do
      now = DateTime.utc_now(:second)

      case AdminTechnologySuggestionRepository.impl().decline(
             id,
             Text.blank_to_nil(reason),
             viewer.id,
             now
           ) do
        :ok ->
          {:ok, id}

        {:error, :not_pending} ->
          {:error, {:invalid, [base: "This suggestion has already been reviewed."]}}

        {:error, :not_found} ->
          {:error, :not_found}
      end
    end
  end

  defp check_reason(reason) do
    if Text.too_long?(reason, @reason_max),
      do: {:error, {:invalid, [decline_reason: Text.too_long_message(@reason_max)]}},
      else: :ok
  end
end
