defmodule OpenSbcWeb.ControllerHelpers do
  @moduledoc false

  import Plug.Conn
  import Phoenix.Controller

  @page_keys [
    :page_title,
    :page_description,
    :section,
    :canonical_path,
    :og_image,
    :og_type,
    :flush
  ]

  def put_page(conn, attributes) do
    Enum.reduce(attributes, conn, fn {key, value}, conn when key in @page_keys ->
      assign(conn, key, value)
    end)
  end

  def not_found(conn) do
    conn
    |> put_status(:not_found)
    |> put_layout(html: {OpenSbcWeb.Layouts, :app})
    |> put_view(html: OpenSbcWeb.ErrorHTML)
    |> render(:"404")
    |> halt()
  end

  def forbidden(conn) do
    conn
    |> put_status(:forbidden)
    |> put_layout(html: {OpenSbcWeb.Layouts, :app})
    |> put_view(html: OpenSbcWeb.ErrorHTML)
    |> render(:"403")
    |> halt()
  end

  def local_path(value, fallback \\ "/")

  def local_path("/" <> rest = path, fallback) when byte_size(path) <= 2048 do
    if String.starts_with?(rest, ["/", "\\"]) or
         String.contains?(path, ["\\", "%09", "%5C", "%5c"]) or
         String.match?(path, ~r/[\x00-\x1F\x7F]/),
       do: fallback,
       else: path
  end

  def local_path(_value, fallback), do: fallback

  def form_for(params, name, errors \\ []) do
    Phoenix.Component.to_form(params,
      as: name,
      errors: Enum.map(errors, fn {field, message} -> {field, {message, []}} end)
    )
  end

  def redisplayable(submitted) do
    Map.new(submitted, fn
      {key, value} when is_binary(value) -> {key, value}
      {key, _value} -> {key, ""}
    end)
  end

  def page_number(params) do
    with value when is_binary(value) <- Map.get(params, "page", "1"),
         {page, ""} when page >= 1 and page <= 10_000 <- Integer.parse(value) do
      page
    else
      _invalid -> 1
    end
  end
end
