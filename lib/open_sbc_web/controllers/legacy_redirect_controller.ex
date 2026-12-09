defmodule OpenSbcWeb.LegacyRedirectController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Directory.Application.{FetchSandboxSummary, FindShareImage}
  alias OpenSbc.Directory.Domain.{DirectoryQuery, RecordId}
  alias OpenSbcWeb.{DirectoryComponents, MediaUrls}

  @legacy_directory_keys ~w(q dimension website client access tech sort page)
  @passed_review_keys ~w(q stars sort page)
  @passed_people_keys ~w(q page)

  def sandbox(conn, %{"id" => id}) do
    rest = Map.get(conn.path_params, "rest", [])

    with {:ok, sandbox_id} <- RecordId.parse(id),
         {:ok, sandbox} <- FetchSandboxSummary.call(sandbox_id, conn.assigns.viewer),
         {:ok, path} <- sandbox_path(sandbox.slug, rest, conn.query_params) do
      moved(conn, path)
    else
      _not_found -> not_found(conn)
    end
  end

  def og_image(conn, %{"kind" => kind, "file" => file}) do
    with [_match, digits] <- Regex.run(~r/^([0-9]{1,16})\.png$/, file),
         {:ok, id} <- RecordId.parse(digits),
         {:ok, image_file} <- FindShareImage.call(kind, id) do
      moved(conn, share_image_path(image_file))
    else
      _not_found -> not_found(conn)
    end
  end

  def to_sign_in(conn, params), do: moved(conn, with_query(~p"/sign-in", safe_next(params)))

  def to_sign_up(conn, params), do: conn |> remember_return_path(params) |> moved(~p"/sign-up")

  def to_password_forgot(conn, _params), do: moved(conn, ~p"/password/forgot")

  def to_password_reset(conn, params) do
    case token(params) do
      {:ok, token} -> moved(conn, ~p"/password/reset/#{token}")
      :error -> moved(conn, ~p"/password/forgot")
    end
  end

  def to_email_confirmation(conn, params) do
    case token(params) do
      {:ok, token} -> moved(conn, ~p"/email/confirm/#{token}")
      :error -> not_found(conn)
    end
  end

  def to_people(conn, params) do
    moved(conn, with_query(~p"/people", passed(params, @passed_people_keys)))
  end

  def to_community(conn, _params), do: moved(conn, ~p"/community")

  def to_admin_sandboxes(conn, params) do
    moved(conn, with_query(~p"/admin/sandboxes", passed(params, ~w(q status access notice page))))
  end

  def to_admin_banners(conn, _params), do: moved(conn, ~p"/admin/banners")

  def to_admin_user(conn, %{"id" => id}) do
    case RecordId.parse(id) do
      {:ok, user_id} -> moved(conn, ~p"/admin/users/#{user_id}")
      _invalid -> not_found(conn)
    end
  end

  @spec directory_redirect(Plug.Conn.t()) :: {:ok, String.t()} | :none
  def directory_redirect(%Plug.Conn{query_string: ""}), do: :none

  def directory_redirect(%Plug.Conn{query_string: query_string}) do
    pairs = decode_pairs(query_string)

    if Enum.any?(pairs, fn {key, _value} -> key in @legacy_directory_keys end) do
      query = pairs |> legacy_directory_params() |> DirectoryQuery.from_params()
      {:ok, DirectoryComponents.index_path(query)}
    else
      :none
    end
  end

  defp sandbox_path(slug, [], query_params), do: {:ok, tab_path(slug, query_params)}

  defp sandbox_path(slug, ["reviews"], query_params) do
    {:ok, with_query(~p"/sandboxes/#{slug}/reviews", passed(query_params, @passed_review_keys))}
  end

  defp sandbox_path(slug, ["suggestions"], _query_params),
    do: {:ok, ~p"/sandboxes/#{slug}/suggestions"}

  defp sandbox_path(slug, ["updates"], _query_params), do: {:ok, ~p"/sandboxes/#{slug}/updates"}

  defp sandbox_path(slug, ["updates", "new"], _query_params),
    do: {:ok, ~p"/sandboxes/#{slug}/updates/new"}

  defp sandbox_path(slug, ["updates", "edit", update_id], _query_params) do
    with {:ok, id} <- RecordId.parse(update_id),
         do: {:ok, ~p"/sandboxes/#{slug}/updates/#{id}/edit"}
  end

  defp sandbox_path(slug, ["updates", update_id], _query_params) do
    with {:ok, id} <- RecordId.parse(update_id), do: {:ok, ~p"/sandboxes/#{slug}/updates/#{id}"}
  end

  defp sandbox_path(slug, ["jobs"], _query_params), do: {:ok, ~p"/sandboxes/#{slug}/jobs"}

  defp sandbox_path(slug, ["jobs", "new"], _query_params),
    do: {:ok, ~p"/sandboxes/#{slug}/jobs/new"}

  defp sandbox_path(_slug, ["jobs", job_id, "edit"], _query_params) do
    with {:ok, id} <- RecordId.parse(job_id), do: {:ok, ~p"/jobs/#{id}/edit"}
  end

  defp sandbox_path(slug, ["technologies"], _query_params),
    do: {:ok, ~p"/sandboxes/#{slug}/technologies"}

  defp sandbox_path(slug, ["edit"], _query_params), do: {:ok, ~p"/manage/#{slug}/edit"}

  defp sandbox_path(slug, ["verification"], _query_params),
    do: {:ok, ~p"/manage/#{slug}/verification"}

  defp sandbox_path(_slug, _rest, _query_params), do: {:error, :not_found}

  defp tab_path(slug, %{"tab" => "updates"}), do: ~p"/sandboxes/#{slug}/updates"
  defp tab_path(slug, %{"tab" => "jobs"}), do: ~p"/sandboxes/#{slug}/jobs"
  defp tab_path(slug, %{"tab" => "technologies"}), do: ~p"/sandboxes/#{slug}/technologies"
  defp tab_path(slug, %{"tab" => "suggestions"}), do: ~p"/sandboxes/#{slug}/suggestions"
  defp tab_path(slug, %{"tab" => "review"}), do: ~p"/sandboxes/#{slug}/reviews"
  defp tab_path(slug, %{"review" => _reviewer}), do: ~p"/sandboxes/#{slug}/reviews"
  defp tab_path(slug, _query_params), do: ~p"/sandboxes/#{slug}"

  defp share_image_path(nil), do: ~p"/images/brand/icon.png"
  defp share_image_path(file), do: MediaUrls.url(file)

  defp moved(conn, path), do: conn |> put_status(301) |> redirect(to: path)

  defp remember_return_path(conn, params) do
    case safe_next(params) do
      [{"next", path}] -> put_session(conn, "return_to", path)
      [] -> conn
    end
  end

  defp safe_next(%{"next" => next}) when is_binary(next) and byte_size(next) <= 2048 do
    case local_path(next, nil) do
      nil -> []
      path -> [{"next", path}]
    end
  end

  defp safe_next(_params), do: []

  defp token(%{"token" => token}) when is_binary(token) do
    if String.match?(token, ~r/^[A-Za-z0-9_-]{16,128}$/), do: {:ok, token}, else: :error
  end

  defp token(_params), do: :error

  defp passed(params, keys) do
    Enum.flat_map(keys, fn key ->
      case Map.get(params, key) do
        value when is_binary(value) and value != "" and byte_size(value) <= 200 -> [{key, value}]
        _other -> []
      end
    end)
  end

  defp with_query(path, []), do: path
  defp with_query(path, pairs), do: path <> "?" <> URI.encode_query(pairs)

  defp decode_pairs(query_string) do
    query_string |> URI.query_decoder() |> Enum.take(64)
  rescue
    ArgumentError -> []
  end

  defp legacy_directory_params(pairs) do
    Enum.reduce(pairs, %{}, fn
      {"q", value}, params -> Map.put(params, "q", value)
      {"dimension", value}, params -> Map.put(params, "dimension", value)
      {"website", value}, params -> Map.put(params, "status", value)
      {"access", value}, params -> Map.put(params, "access", value)
      {"tech", value}, params -> Map.update(params, "tech", [value], &(&1 ++ [value]))
      {"sort", "rating"}, params -> Map.put(params, "sort", "rating")
      {"sort", "name"}, params -> Map.put(params, "sort", "name")
      _ignored, params -> params
    end)
  end
end
