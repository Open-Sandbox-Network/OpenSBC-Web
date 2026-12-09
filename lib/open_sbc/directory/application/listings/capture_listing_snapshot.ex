defmodule OpenSbc.Directory.Application.Listings.CaptureListingSnapshot do
  @moduledoc false

  alias OpenSbc.Directory.Application.{FetchSandboxSummary, OverviewReader}

  @spec call(pos_integer()) :: {:ok, map()} | {:error, :not_found}
  def call(sandbox_id) do
    with {:ok, sandbox} <- FetchSandboxSummary.call(sandbox_id, nil) do
      {:ok,
       %{
         "name" => sandbox.name,
         "description" => sandbox.description,
         "website_url" => sandbox.website_url,
         "tags" => sandbox.tags,
         "dimension" => sandbox.dimension,
         "access_stage" => sandbox.access_stage,
         "average_rating" => sandbox.average_rating,
         "rating_count" => sandbox.rating_count,
         "review_count" => sandbox.review_count,
         "icon_file" => sandbox.icon_file,
         "screenshots" =>
           Enum.map(
             OverviewReader.impl().screenshots(sandbox.id),
             &%{"file" => &1.file, "caption" => &1.caption}
           )
       }}
    end
  end
end
