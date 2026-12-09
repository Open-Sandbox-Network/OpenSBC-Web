defmodule OpenSbc.Technologies.Application.ShowSandboxStack do
  @moduledoc false

  alias OpenSbc.Accounts.Domain.Viewer
  alias OpenSbc.Directory.Application.FetchSandboxSummary
  alias OpenSbc.Directory.Domain.SandboxSummary

  alias OpenSbc.Technologies.Application.{
    StackRepository,
    SuggestionRepository,
    TechnologyCatalogue
  }

  alias OpenSbc.Technologies.Domain.{
    Category,
    SandboxStack,
    StackAccess,
    StackEntry,
    Suggestion,
    Technology
  }

  @suggestion_limit 30

  @type page :: %{
          sandbox: SandboxSummary.t(),
          groups: [SandboxStack.group_section()],
          entries: [StackEntry.t()],
          technology_count: non_neg_integer(),
          category_count: non_neg_integer(),
          suggestions: [Suggestion.t()],
          categories: [Category.t()],
          vocabulary: [Technology.t()],
          can_manage: boolean(),
          can_suggest: boolean(),
          can_vote: boolean(),
          creates_missing: boolean()
        }

  @spec call(String.t(), Viewer.t() | nil) :: {:ok, page()} | {:error, :not_found}
  def call(sandbox_slug, viewer) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(sandbox_slug, viewer) do
      entries = StackRepository.impl().entries(sandbox.id)
      labels = StackRepository.impl().labels(sandbox.id)
      signed_in = viewer != nil

      {:ok,
       %{
         sandbox: sandbox,
         groups: SandboxStack.group(entries, labels),
         entries: entries,
         technology_count: SandboxStack.technology_count(entries),
         category_count: SandboxStack.category_count(entries),
         suggestions:
           SuggestionRepository.impl().list_open(
             sandbox.id,
             viewer && viewer.id,
             @suggestion_limit
           ),
         categories: if(signed_in, do: TechnologyCatalogue.impl().list_categories(), else: []),
         vocabulary: if(signed_in, do: TechnologyCatalogue.impl().list_technologies(), else: []),
         can_manage: StackAccess.manage?(sandbox, viewer),
         can_suggest: StackAccess.suggest?(viewer),
         can_vote: signed_in,
         creates_missing: signed_in and StackAccess.create_missing?(viewer)
       }}
    end
  end
end
