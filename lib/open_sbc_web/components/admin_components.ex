defmodule OpenSbcWeb.AdminComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  @sections [
    {:dashboard, "Overview", "/admin"},
    {:sandboxes, "Sandboxes", "/admin/sandboxes"},
    {:users, "Users", "/admin/users"},
    {:claims, "Claims", "/admin/claims"},
    {:suggestions, "Suggestions", "/admin/suggestions"},
    {:technologies, "Technologies", "/admin/technologies"},
    {:technology_suggestions, "Technology suggestions", "/admin/technology-suggestions"},
    {:record_suggestions, "Record suggestions", "/admin/record-suggestions"},
    {:verifications, "Verifications", "/admin/verifications"},
    {:feature_flags, "Feature flags", "/admin/feature-flags"},
    {:rollout, "Job guidance", "/admin/rollout"},
    {:promotions, "Promotions", "/admin/promotions"},
    {:support, "Support", "/admin/support"},
    {:banners, "Banners", "/admin/banners"},
    {:content, "Content", "/admin/owner-content"}
  ]

  @status_tones %{
    "pending" => "warning",
    "lapsed" => "warning",
    "paused" => "warning",
    "draft" => "warning",
    "approved" => "positive",
    "verified" => "positive",
    "published" => "positive",
    "open" => "positive",
    "rejected" => "danger",
    "declined" => "danger",
    "revoked" => "danger"
  }

  attr :current, :atom, required: true
  attr :title, :string, required: true
  attr :lede, :string, default: nil
  slot :crumb
  slot :actions
  slot :inner_block, required: true

  def admin_shell(assigns) do
    assigns = assign(assigns, :sections, @sections)

    ~H"""
    <div class="container admin-page">
      <nav class="tabs admin-nav" aria-label="Administration">
        <a
          :for={{key, label, href} <- @sections}
          href={href}
          aria-current={key == @current && "page"}
        >
          {label}
        </a>
      </nav>
      <.page_header title={@title} lede={@lede}>
        <:breadcrumbs :if={@current != :dashboard}>
          <li><a href={~p"/admin"}>Administration</a></li>
          {render_slot(@crumb)}
        </:breadcrumbs>
        <:actions :if={@actions != []}>{render_slot(@actions)}</:actions>
      </.page_header>
      <div class="stack stack--loose">{render_slot(@inner_block)}</div>
    </div>
    """
  end

  attr :href, :string, required: true
  attr :value, :integer, required: true
  attr :label, :string, required: true
  attr :attention, :boolean, default: false

  def admin_stat(assigns) do
    ~H"""
    <a
      href={@href}
      class={["card card--interactive admin-stat", @attention && "admin-stat--attention"]}
    >
      <span class="stat__value">{@value}</span>
      <span class="stat__label">{@label}</span>
    </a>
    """
  end

  attr :label, :string, required: true
  attr :options, :list, required: true
  attr :current, :string, required: true
  attr :path, :string, required: true
  attr :params, :map, default: %{}
  attr :key, :string, default: "status"

  def filter_links(assigns) do
    ~H"""
    <nav class="segmented admin-segmented" aria-label={@label}>
      <a
        :for={{value, text} <- @options}
        href={filter_href(@path, @params, @key, value)}
        aria-current={value == @current && "true"}
      >
        {text}
      </a>
    </nav>
    """
  end

  attr :status, :string, required: true

  def status_badge(assigns) do
    assigns = assign(assigns, :tone, Map.get(@status_tones, assigns.status))

    ~H"""
    <.badge tone={@tone}>{String.capitalize(@status)}</.badge>
    """
  end

  attr :errors, :list, required: true
  attr :fields, :list, default: [:base]

  def form_errors(assigns) do
    messages = for {field, message} <- assigns.errors, field in assigns.fields, do: message
    assigns = assign(assigns, :messages, messages)

    ~H"""
    <.notice :if={@errors != []} tone="danger" icon="alert">
      <p :for={message <- @messages}>{message}</p>
      <p :if={@messages == []}>Some details need attention. Check the fields marked below.</p>
    </.notice>
    """
  end

  attr :name, :string, required: true
  attr :legend, :string, required: true
  attr :groups, :list, required: true
  attr :selected, :list, default: []
  attr :errors, :list, default: []

  def category_choices(assigns) do
    ~H"""
    <fieldset class="fieldset admin-choices">
      <legend>{@legend}</legend>
      <input type="hidden" name={@name} value="" />
      <div :for={{label, categories} <- @groups} class="stack stack--tight">
        <p class="field__label">{label}</p>
        <div class="admin-choices__grid">
          <label :for={category <- categories} class="choice">
            <input
              type="checkbox"
              name={@name}
              value={category.id}
              checked={category.id in @selected}
            />
            <span>{category.name}</span>
          </label>
        </div>
      </div>
      <p :for={message <- @errors} class="field__error">
        <.icon name="alert" class="icon--small" />
        {message}
      </p>
    </fieldset>
    """
  end

  attr :username, :string, default: nil
  attr :user_id, :integer, default: nil

  def person(assigns) do
    ~H"""
    <a :if={@username && @user_id} href={~p"/admin/users/#{@user_id}"}>{@username}</a>
    <span :if={@username && !@user_id}>{@username}</span>
    <span :if={!@username} class="subtle">a deleted account</span>
    """
  end

  @spec errors_for([{atom(), String.t()}], atom()) :: [String.t()]
  def errors_for(errors, field), do: for({^field, message} <- errors, do: message)

  @spec display_name(map()) :: String.t()
  def display_name(%{display_name: name}) when is_binary(name) and name != "", do: name
  def display_name(%{username: username}), do: username

  @spec media_url(String.t() | nil) :: String.t() | nil
  def media_url(file), do: OpenSbcWeb.MediaUrls.url(file)

  @spec web_link(term()) :: String.t() | nil
  def web_link(url) when is_binary(url) do
    if String.starts_with?(String.downcase(url), ["http://", "https://"]), do: url
  end

  def web_link(_url), do: nil

  @spec count_noun(non_neg_integer(), String.t(), String.t()) :: String.t()
  def count_noun(1, singular, _plural), do: "1 #{singular}"
  def count_noun(count, _singular, plural), do: "#{count} #{plural}"

  @spec selected_ids(term()) :: [pos_integer()]
  def selected_ids(values) when is_list(values) do
    Enum.flat_map(values, fn
      value when is_integer(value) ->
        [value]

      value when is_binary(value) ->
        case Integer.parse(value) do
          {id, ""} -> [id]
          _other -> []
        end

      _value ->
        []
    end)
  end

  def selected_ids(_values), do: []

  defp filter_href(path, params, key, value) do
    query = params |> Map.delete("page") |> Map.put(key, value)
    path <> "?" <> URI.encode_query(query)
  end
end
