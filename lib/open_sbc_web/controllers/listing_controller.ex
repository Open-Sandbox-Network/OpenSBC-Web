defmodule OpenSbcWeb.ListingController do
  use OpenSbcWeb, :controller

  alias OpenSbc.Directory.Application.Listings.{
    AddScreenshot,
    CreateListing,
    FetchListingQuota,
    LoadListingEditor,
    RemoveScreenshot,
    UpdateListing
  }

  alias OpenSbc.Directory.Domain.Listings.ListingFields
  alias OpenSbc.Directory.Domain.RecordId

  @locked "An administrator locked this sandbox. You cannot edit it now."
  @rate_limited "Too many attempts. Wait a few minutes and try again."
  @new_defaults %{"dimension" => "3D", "access_stage" => "Open"}

  def new(conn, _params) do
    render_new(conn, @new_defaults, [])
  end

  def create(conn, params) do
    listing_params = nested(params, "listing")

    case CreateListing.call(conn.assigns.viewer, listing_params, uploads(listing_params)) do
      {:ok, %{slug: slug}} ->
        conn
        |> put_flash(:info, "Sandbox listed. Add screenshots or check the details below.")
        |> redirect(to: ~p"/manage/#{slug}/edit")

      {:error, {:invalid, errors}} ->
        render_new(conn, listing_params, errors, status: 422)

      {:error, :rate_limited} ->
        render_new(conn, listing_params, [], status: 429, notice: @rate_limited)

      {:error, :limit_reached} ->
        conn
        |> put_flash(
          :error,
          "You reached your listing limit. Ask an administrator if you need more."
        )
        |> redirect(to: ~p"/manage")

      {:error, :forbidden} ->
        forbidden(conn)
    end
  end

  def edit(conn, %{"slug" => slug}) do
    case LoadListingEditor.call(conn.assigns.viewer, slug) do
      {:ok, editor} ->
        render_edit(conn, editor, form_for(form_values(editor.sandbox), "listing"))

      {:error, :not_found} ->
        not_found(conn)

      {:error, :forbidden} ->
        forbidden(conn)
    end
  end

  def update(conn, %{"slug" => slug} = params) do
    listing_params = nested(params, "listing")

    case UpdateListing.call(conn.assigns.viewer, slug, listing_params, uploads(listing_params)) do
      {:ok, %{slug: slug, changed: true}} ->
        conn |> put_flash(:info, "Changes saved.") |> redirect(to: ~p"/manage/#{slug}/edit")

      {:ok, %{slug: slug, changed: false}} ->
        conn |> put_flash(:info, "Nothing changed.") |> redirect(to: ~p"/manage/#{slug}/edit")

      {:error, {:invalid, errors}} ->
        rerender_edit(conn, slug,
          listing_form: form_for(form_params(listing_params), "listing", errors)
        )

      {:error, :locked} ->
        conn |> put_flash(:error, @locked) |> redirect(to: ~p"/manage/#{slug}/edit")

      {:error, :not_found} ->
        not_found(conn)

      {:error, :forbidden} ->
        forbidden(conn)
    end
  end

  def add_screenshot(conn, %{"slug" => slug} = params) do
    screenshot_params = nested(params, "screenshot")
    upload = upload_path(screenshot_params["file"])

    case AddScreenshot.call(conn.assigns.viewer, slug, upload, screenshot_params) do
      {:ok, %{slug: slug}} ->
        conn
        |> put_flash(:info, "Screenshot added.")
        |> redirect(to: ~p"/manage/#{slug}/edit" <> "#screenshots")

      {:error, {:invalid, errors}} ->
        form =
          screenshot_params
          |> form_params()
          |> Map.put_new("file", "")
          |> form_for("screenshot", errors)

        rerender_edit(conn, slug, screenshot_form: form)

      {:error, :locked} ->
        conn |> put_flash(:error, @locked) |> redirect(to: ~p"/manage/#{slug}/edit")

      {:error, :not_found} ->
        not_found(conn)

      {:error, :forbidden} ->
        forbidden(conn)
    end
  end

  def remove_screenshot(conn, %{"slug" => slug, "id" => id}) do
    with {:ok, screenshot_id} <- RecordId.parse(id),
         {:ok, %{slug: slug}} <- RemoveScreenshot.call(conn.assigns.viewer, slug, screenshot_id) do
      conn
      |> put_flash(:info, "Screenshot removed.")
      |> redirect(to: ~p"/manage/#{slug}/edit" <> "#screenshots")
    else
      {:error, :locked} ->
        conn |> put_flash(:error, @locked) |> redirect(to: ~p"/manage/#{slug}/edit")

      {:error, :forbidden} ->
        forbidden(conn)

      _not_found ->
        not_found(conn)
    end
  end

  defp render_new(conn, params, errors, options \\ []) do
    {:ok, quota} = FetchListingQuota.call(conn.assigns.viewer)

    conn
    |> put_status(Keyword.get(options, :status, 200))
    |> put_page(page_title: "List a sandbox")
    |> render(:new,
      quota: quota,
      form: form_for(form_params(params), "listing", errors),
      notice: Keyword.get(options, :notice)
    )
  end

  defp rerender_edit(conn, slug, forms) do
    case LoadListingEditor.call(conn.assigns.viewer, slug) do
      {:ok, editor} ->
        conn
        |> put_status(422)
        |> render_edit(
          editor,
          Keyword.get_lazy(forms, :listing_form, fn ->
            form_for(form_values(editor.sandbox), "listing")
          end),
          Keyword.get(forms, :screenshot_form, form_for(%{}, "screenshot"))
        )

      {:error, :not_found} ->
        not_found(conn)

      {:error, :forbidden} ->
        forbidden(conn)
    end
  end

  defp render_edit(conn, editor, listing_form, screenshot_form \\ form_for(%{}, "screenshot")) do
    conn
    |> put_page(page_title: "Edit #{editor.sandbox.name}")
    |> render(:edit, editor: editor, form: listing_form, screenshot_form: screenshot_form)
  end

  defp form_values(sandbox) do
    fields = ListingFields.from_summary(sandbox)

    %{
      "name" => fields.name,
      "website_url" => fields.website_url,
      "website_status" => fields.website_status,
      "client_status" => fields.client_status,
      "dimension" => fields.dimension,
      "access_stage" => fields.access_stage,
      "discord_invite" => fields.discord_invite,
      "community_url" => fields.community_url,
      "description" => fields.description,
      "tags" => fields.tags
    }
  end

  defp form_params(params) do
    Map.new(params, fn
      {key, %Plug.Upload{}} -> {key, ""}
      pair -> pair
    end)
  end

  defp nested(params, key) do
    case Map.get(params, key) do
      %{} = nested -> nested
      _missing -> %{}
    end
  end

  defp uploads(listing_params) do
    %{icon: upload_path(listing_params["icon"]), banner: upload_path(listing_params["banner"])}
  end

  defp upload_path(%Plug.Upload{path: path}), do: path
  defp upload_path(_value), do: nil
end
