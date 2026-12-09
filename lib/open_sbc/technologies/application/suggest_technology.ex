defmodule OpenSbc.Technologies.Application.SuggestTechnology do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Protection.Application.VerifyHuman

  alias OpenSbc.Technologies.Application.{
    StackRepository,
    SuggestionRepository,
    TechnologyCatalogue
  }

  alias OpenSbc.Technologies.Domain.{StackAccess, SuggestionInput}

  @type error ::
          :not_found
          | :forbidden
          | :suggestions_banned
          | :cooling_down
          | :human_check_failed
          | :human_check_unavailable
          | {:invalid, [{atom(), String.t()}]}

  @spec call(Viewer.t() | nil, String.t(), map(), term(), String.t() | nil) ::
          {:ok, %{sandbox_slug: String.t()}} | {:error, error()}
  def call(nil, _sandbox_slug, _params, _human_token, _remote_ip), do: {:error, :forbidden}

  def call(%Viewer{} = viewer, sandbox_slug, params, human_token, remote_ip)
      when is_map(params) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(sandbox_slug, viewer),
         :ok <- allowed(viewer),
         {:ok, input} <- SuggestionInput.parse(params),
         {:ok, technology, category} <- resolve(input),
         {:ok, target} <- SuggestionInput.target(input, technology, category),
         :ok <- not_listed(sandbox, target),
         :ok <- cooled_down(viewer),
         :ok <- human(human_token, remote_ip) do
      :ok = SuggestionRepository.impl().insert(new_suggestion(sandbox, viewer, input, target))
      {:ok, %{sandbox_slug: sandbox.slug}}
    end
  end

  defp allowed(viewer) do
    if StackAccess.suggest?(viewer), do: :ok, else: {:error, :suggestions_banned}
  end

  defp resolve(%SuggestionInput{} = input) do
    technology = lookup(input.technology_id, &TechnologyCatalogue.impl().fetch_technology(&1))
    category = lookup(input.category_id, &TechnologyCatalogue.impl().fetch_category(&1))

    errors =
      missing(technology, :technology_id, "Choose a technology from the list.") ++
        missing(category, :category_id, "Choose a category from the list.")

    case errors do
      [] -> {:ok, found(technology), found(category)}
      _missing -> {:error, {:invalid, errors}}
    end
  end

  defp lookup(nil, _fetch), do: :none
  defp lookup(id, fetch), do: fetch.(id)

  defp missing({:error, :not_found}, field, message), do: [{field, message}]
  defp missing(_result, _field, _message), do: []

  defp found({:ok, value}), do: value
  defp found(:none), do: nil

  defp not_listed(%SandboxSummary{} = sandbox, {:existing, technology}) do
    if StackRepository.impl().listed?(sandbox.id, technology.id),
      do:
        {:error, {:invalid, [technology_id: "#{sandbox.name} already lists #{technology.name}."]}},
      else: :ok
  end

  defp not_listed(_sandbox, {:proposed, _name, _slug}), do: :ok

  defp cooled_down(viewer) do
    latest = SuggestionRepository.impl().latest_at(viewer.id)

    if SuggestionInput.cooling_down?(latest, DateTime.utc_now()),
      do: {:error, :cooling_down},
      else: :ok
  end

  defp human(human_token, remote_ip) do
    token = if is_binary(human_token), do: human_token, else: nil

    case VerifyHuman.call(token, remote_ip) do
      :ok -> :ok
      {:error, :failed} -> {:error, :human_check_failed}
      {:error, :unavailable} -> {:error, :human_check_unavailable}
    end
  end

  defp new_suggestion(sandbox, viewer, input, target) do
    {technology_id, proposed_name, proposed_slug} =
      case target do
        {:existing, technology} -> {technology.id, nil, nil}
        {:proposed, name, slug} -> {nil, name, slug}
      end

    %{
      sandbox_id: sandbox.id,
      user_id: viewer.id,
      technology_id: technology_id,
      proposed_name: proposed_name,
      proposed_slug: proposed_slug,
      category_id: input.category_id,
      note: if(input.note == "", do: nil, else: input.note),
      source_url: input.source_url
    }
  end
end
