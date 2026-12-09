defmodule OpenSbc.Community.Application.SitemapReader do
  @moduledoc false

  @type sandbox_tab :: :reviews | :updates | :jobs | :technologies | :suggestions

  @callback published_sandboxes(limit :: pos_integer()) :: [
              %{slug: String.t(), updated_at: DateTime.t(), tabs: [sandbox_tab()]}
            ]
  @callback used_technologies(limit :: pos_integer()) :: [
              %{slug: String.t(), updated_at: DateTime.t()}
            ]
  @callback open_jobs(today :: Date.t(), limit :: pos_integer()) :: [
              %{id: pos_integer(), updated_at: DateTime.t()}
            ]

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
