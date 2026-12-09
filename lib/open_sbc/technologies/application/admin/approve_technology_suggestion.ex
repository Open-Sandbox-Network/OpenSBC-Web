defmodule OpenSbc.Technologies.Application.Admin.ApproveTechnologySuggestion do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Admin.AccountPolicy
  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Site.Domain.Admin.Input

  alias OpenSbc.Technologies.Application.Admin.{
    AdminTechnologySuggestionRepository,
    StoreTechnologyIcon
  }

  alias OpenSbc.Technologies.Domain.TechnologySlug

  @spec call(Viewer.t() | nil, term(), term(), Path.t() | nil) ::
          {:ok, pos_integer()}
          | {:error, :forbidden | :not_found | {:invalid, [{atom(), String.t()}]}}
  def call(viewer, id, category, icon_path) do
    repository = AdminTechnologySuggestionRepository.impl()

    with :ok <- AccountPolicy.require_staff(viewer),
         {:ok, id} <- Input.id(id),
         {:ok, picked_category} <- category_choice(repository, category),
         {:ok, icon} <- StoreTechnologyIcon.call(icon_path) do
      now = DateTime.utc_now(:second)
      icon_media_id = Map.get(icon, :icon_media_id)

      repository.transaction(fn ->
        with {:ok, suggestion} <- repository.suggestion(id),
             :ok <- pending(suggestion.status),
             {:ok, technology_id} <-
               resolve_technology(repository, suggestion, icon_media_id, viewer.id) do
          category_id = chosen_category(picked_category, suggestion)
          :ok = link_category(repository, technology_id, category_id)
          :ok = repository.assign(suggestion.sandbox_id, technology_id, category_id, viewer.id)
          :ok = repository.mark_approved(id, technology_id, category_id, viewer.id, now)
          {:ok, technology_id}
        end
      end)
    end
  end

  defp category_choice(_repository, nil), do: {:ok, :suggested}
  defp category_choice(_repository, ""), do: {:ok, nil}

  defp category_choice(repository, value) do
    with {:ok, category_id} <- Input.id(value),
         true <- repository.category_exists?(category_id) do
      {:ok, category_id}
    else
      _invalid -> {:error, {:invalid, [category_id: "Choose a category from the list."]}}
    end
  end

  defp chosen_category(:suggested, suggestion), do: suggestion.category_id
  defp chosen_category(category_id, _suggestion), do: category_id

  defp pending("pending"), do: :ok

  defp pending(_status),
    do: {:error, {:invalid, [base: "This suggestion has already been reviewed."]}}

  defp resolve_technology(_repository, %{technology_id: technology_id}, _icon_media_id, _actor_id)
       when is_integer(technology_id),
       do: {:ok, technology_id}

  defp resolve_technology(
         repository,
         %{proposed_name: name} = suggestion,
         icon_media_id,
         actor_id
       )
       when is_binary(name) and name != "" do
    slug = suggestion.proposed_slug || TechnologySlug.from_name(name)

    case repository.technology_by_slug(slug) do
      nil -> repository.insert_technology(name, slug, icon_media_id, actor_id)
      technology_id -> {:ok, technology_id}
    end
  end

  defp resolve_technology(_repository, _suggestion, _icon_media_id, _actor_id) do
    {:error,
     {:invalid, [base: "This suggestion does not name a technology. Decline it instead."]}}
  end

  defp link_category(_repository, _technology_id, nil), do: :ok

  defp link_category(repository, technology_id, category_id),
    do: repository.link_category(technology_id, category_id)
end
