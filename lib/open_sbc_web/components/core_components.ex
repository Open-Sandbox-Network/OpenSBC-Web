defmodule OpenSbcWeb.CoreComponents do
  @moduledoc false

  use Phoenix.Component

  use Phoenix.VerifiedRoutes,
    endpoint: OpenSbcWeb.Endpoint,
    router: OpenSbcWeb.Router,
    statics: OpenSbcWeb.static_paths()

  attr :name, :string, required: true
  attr :class, :string, default: nil
  attr :label, :string, default: nil

  def icon(assigns) do
    ~H"""
    <svg
      class={["icon", @class]}
      aria-hidden={if @label, do: "false", else: "true"}
      role={@label && "img"}
      aria-label={@label}
    >
      <use href={~p"/images/icons.svg" <> "#" <> @name} />
    </svg>
    """
  end

  attr :type, :string, default: "button"
  attr :variant, :string, default: nil, values: [nil, "primary", "quiet", "danger"]
  attr :size, :string, default: nil, values: [nil, "small", "large"]
  attr :block, :boolean, default: false
  attr :class, :string, default: nil
  attr :rest, :global, include: ~w(name value form disabled formaction formmethod)
  slot :inner_block, required: true

  def button(assigns) do
    ~H"""
    <button type={@type} class={button_classes(assigns)} {@rest}>
      {render_slot(@inner_block)}
    </button>
    """
  end

  attr :variant, :string, default: nil, values: [nil, "primary", "quiet", "danger"]
  attr :size, :string, default: nil, values: [nil, "small", "large"]
  attr :block, :boolean, default: false
  attr :class, :string, default: nil
  attr :rest, :global, include: ~w(href navigate patch method target rel download)
  slot :inner_block, required: true

  def link_button(assigns) do
    ~H"""
    <.link class={button_classes(assigns)} {@rest}>
      {render_slot(@inner_block)}
    </.link>
    """
  end

  defp button_classes(assigns) do
    [
      "button",
      assigns.variant && "button--#{assigns.variant}",
      assigns.size && "button--#{assigns.size}",
      assigns.block && "button--block",
      assigns.class
    ]
  end

  attr :action, :string, required: true
  attr :method, :string, default: "post"
  attr :variant, :string, default: nil, values: [nil, "primary", "quiet", "danger"]
  attr :size, :string, default: nil, values: [nil, "small", "large"]
  attr :block, :boolean, default: false
  attr :class, :string, default: nil
  attr :params, :map, default: %{}
  attr :rest, :global
  slot :inner_block, required: true

  def action_button(assigns) do
    ~H"""
    <form action={@action} method="post" class="action-form">
      <input type="hidden" name="_csrf_token" value={Phoenix.Controller.get_csrf_token()} />
      <input :if={@method != "post"} type="hidden" name="_method" value={@method} />
      <input :for={{name, value} <- @params} type="hidden" name={name} value={value} />
      <button type="submit" class={button_classes(assigns)} {@rest}>
        {render_slot(@inner_block)}
      </button>
    </form>
    """
  end

  attr :id, :any, default: nil
  attr :name, :any
  attr :label, :string, default: nil
  attr :hint, :string, default: nil
  attr :optional, :boolean, default: false
  attr :value, :any

  attr :type, :string,
    default: "text",
    values:
      ~w(text email password search url number date tel hidden textarea select checkbox file)

  attr :field, Phoenix.HTML.FormField
  attr :errors, :list, default: []
  attr :options, :list, default: []
  attr :prompt, :string, default: nil
  attr :checked, :boolean
  attr :class, :string, default: nil

  attr :rest, :global,
    include:
      ~w(accept autocomplete autofocus disabled inputmode list max maxlength min minlength multiple pattern placeholder readonly required rows size spellcheck step)

  def input(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(field: nil, id: assigns.id || field.id)
    |> assign(:errors, Enum.map(errors, &error_message/1))
    |> assign_new(:name, fn ->
      if assigns.rest[:multiple], do: field.name <> "[]", else: field.name
    end)
    |> assign_new(:value, fn -> field.value end)
    |> input()
  end

  def input(%{type: "hidden"} = assigns) do
    ~H"""
    <input type="hidden" id={@id} name={@name} value={@value} {@rest} />
    """
  end

  def input(%{type: "checkbox"} = assigns) do
    assigns =
      assign_new(assigns, :checked, fn ->
        Phoenix.HTML.Form.normalize_value("checkbox", assigns[:value])
      end)

    ~H"""
    <div class="field">
      <label class="choice">
        <input type="hidden" name={@name} value="false" disabled={@rest[:disabled]} />
        <input type="checkbox" id={@id} name={@name} value="true" checked={@checked} {@rest} />
        <span>
          <span class="field__label">{@label}</span>
          <span :if={@hint} class="field__hint">{@hint}</span>
        </span>
      </label>
      <.field_errors errors={@errors} />
    </div>
    """
  end

  def input(assigns) do
    assigns = assign_new(assigns, :id, fn -> nil end)

    ~H"""
    <div class="field">
      <label :if={@label} for={@id} class="field__label">
        {@label}
        <span :if={@optional} class="field__optional">(optional)</span>
      </label>
      <p :if={@hint} id={@id && "#{@id}-hint"} class="field__hint">{@hint}</p>
      <.control {assigns} />
      <.field_errors errors={@errors} />
    </div>
    """
  end

  defp control(%{type: "textarea"} = assigns) do
    ~H"""
    <textarea
      id={@id}
      name={@name}
      class={["textarea", @class]}
      aria-invalid={@errors != [] && "true"}
      aria-describedby={@hint && @id && "#{@id}-hint"}
      {@rest}
    >{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
    """
  end

  defp control(%{type: "select"} = assigns) do
    ~H"""
    <select
      id={@id}
      name={@name}
      class={["select", @class]}
      aria-invalid={@errors != [] && "true"}
      {@rest}
    >
      <option :if={@prompt} value="">{@prompt}</option>
      {Phoenix.HTML.Form.options_for_select(@options, @value)}
    </select>
    """
  end

  defp control(%{type: "file"} = assigns) do
    ~H"""
    <input
      type="file"
      id={@id}
      name={@name}
      class={["input input--file", @class]}
      aria-invalid={@errors != [] && "true"}
      {@rest}
    />
    """
  end

  defp control(assigns) do
    ~H"""
    <input
      type={@type}
      id={@id}
      name={@name}
      value={Phoenix.HTML.Form.normalize_value(@type, @value)}
      class={["input", @class]}
      aria-invalid={@errors != [] && "true"}
      aria-describedby={@hint && @id && "#{@id}-hint"}
      {@rest}
    />
    """
  end

  attr :errors, :list, default: []

  defp field_errors(assigns) do
    ~H"""
    <p :for={message <- @errors} class="field__error">
      <.icon name="alert" class="icon--small" />
      {message}
    </p>
    """
  end

  defp error_message({message, options}) do
    Enum.reduce(options, message, fn {key, value}, text ->
      String.replace(text, "%{#{key}}", to_string(value))
    end)
  end

  defp error_message(message) when is_binary(message), do: message

  attr :flash, :map, required: true

  def flash_messages(assigns) do
    ~H"""
    <div class="stack" aria-live="polite">
      <div
        :if={message = Phoenix.Flash.get(@flash, :info)}
        class="notice notice--positive"
        role="status"
      >
        <.icon name="check" />
        <p>{message}</p>
      </div>
      <div
        :if={message = Phoenix.Flash.get(@flash, :error)}
        class="notice notice--danger"
        role="alert"
      >
        <.icon name="alert" />
        <p>{message}</p>
      </div>
    </div>
    """
  end

  def json_ld(data) when is_map(data) do
    encoded =
      data
      |> Jason.encode!()
      |> String.replace(["<", ">", "&"], fn
        "<" -> "\\u003c"
        ">" -> "\\u003e"
        "&" -> "\\u0026"
      end)

    {:safe, [~s(<script type="application/ld+json">), encoded, "</script>"]}
  end

  def human_check(assigns) do
    assigns =
      assign(assigns, :site_key, Application.fetch_env!(:open_sbc, :turnstile)[:site_key])

    ~H"""
    <div class="cf-turnstile human-check" data-sitekey={@site_key} data-theme="auto"></div>
    """
  end

  attr :tone, :string, default: nil, values: [nil, "warning", "danger", "positive"]
  attr :icon, :string, default: "info"
  attr :class, :string, default: nil
  slot :inner_block, required: true

  def notice(assigns) do
    ~H"""
    <div class={["notice", @tone && "notice--#{@tone}", @class]}>
      <.icon name={@icon} />
      <div class="stack stack--tight">{render_slot(@inner_block)}</div>
    </div>
    """
  end

  attr :title, :string, required: true
  attr :lede, :string, default: nil
  attr :class, :string, default: nil
  slot :breadcrumbs
  slot :actions
  slot :inner_block

  def page_header(assigns) do
    ~H"""
    <header class={["page-header", @class]}>
      <nav :if={@breadcrumbs != []} aria-label="Breadcrumb">
        <ol class="breadcrumbs">{render_slot(@breadcrumbs)}</ol>
      </nav>
      <div class="cluster cluster--spread">
        <h1>{@title}</h1>
        <div :if={@actions != []} class="cluster">{render_slot(@actions)}</div>
      </div>
      <p :if={@lede} class="page-header__lede">{@lede}</p>
      {render_slot(@inner_block)}
    </header>
    """
  end

  attr :title, :string, required: true
  slot :inner_block
  slot :action

  def empty_state(assigns) do
    ~H"""
    <div class="empty">
      <p class="empty__title">{@title}</p>
      <div :if={@inner_block != []} class="prose prose--compact">{render_slot(@inner_block)}</div>
      {render_slot(@action)}
    </div>
    """
  end

  attr :value, :any, required: true
  attr :count, :integer, default: nil
  attr :size, :string, default: nil, values: [nil, "large"]

  def stars(assigns) do
    assigns = assign(assigns, :rounded, assigns.value && Float.round(assigns.value * 1.0, 1))

    ~H"""
    <span class={["stars", @size && "stars--#{@size}"]}>
      <span class="stars__track" style={"--rating: #{@rounded || 0}"} aria-hidden="true">
        <span class="stars__fill"></span>
      </span>
      <span :if={@rounded}>
        {:erlang.float_to_binary(@rounded, decimals: 1)}<span class="visually-hidden"> out of 5</span>
      </span>
      <span :if={@count} class="muted">({@count})</span>
    </span>
    """
  end

  attr :name, :string, required: true
  attr :src, :string, default: nil
  attr :size, :string, default: nil, values: [nil, "small", "large", "xlarge"]

  def avatar(assigns) do
    ~H"""
    <span class={["avatar", @size && "avatar--#{@size}"]}>
      <img :if={@src} src={@src} alt="" loading="lazy" decoding="async" />
      <span :if={!@src} aria-hidden="true">{initial(@name)}</span>
    </span>
    """
  end

  attr :name, :string, required: true
  attr :src, :string, default: nil
  attr :size, :string, default: nil, values: [nil, "small", "large"]

  def platform_icon(assigns) do
    ~H"""
    <span
      :if={@src}
      class={["platform-icon", @size && "platform-icon--#{@size}"]}
    >
      <img src={@src} alt="" loading="lazy" decoding="async" />
    </span>
    <span
      :if={!@src}
      class={["platform-icon platform-icon--fallback", @size && "platform-icon--#{@size}"]}
      aria-hidden="true"
    >
      {initial(@name)}
    </span>
    """
  end

  defp initial(name) do
    name |> String.trim() |> String.first() |> Kernel.||("?")
  end

  attr :tone, :string, default: nil, values: [nil, "accent", "positive", "warning", "danger"]
  attr :class, :string, default: nil
  slot :inner_block, required: true

  def badge(assigns) do
    ~H"""
    <span class={["badge", @tone && "badge--#{@tone}", @class]}>{render_slot(@inner_block)}</span>
    """
  end

  attr :stage, :string, required: true

  def access_stage(assigns) do
    ~H"""
    <span class={["access-stage", "access-stage--#{access_stage_tone(@stage)}"]}>{@stage}</span>
    """
  end

  defp access_stage_tone("Open"), do: "open"
  defp access_stage_tone("Beta"), do: "beta"
  defp access_stage_tone("Alpha"), do: "alpha"
  defp access_stage_tone(_stage), do: "closed"

  attr :label, :string, required: true

  slot :tab, required: true do
    attr :href, :string, required: true
    attr :current, :boolean
    attr :count, :integer
  end

  def tabs(assigns) do
    ~H"""
    <nav class="tabs" aria-label={@label}>
      <.link
        :for={tab <- @tab}
        href={tab.href}
        aria-current={tab[:current] && "page"}
      >
        {render_slot(tab)}
        <span :if={tab[:count]} class="tabs__count">{tab[:count]}</span>
      </.link>
    </nav>
    """
  end

  @index_sections [
    {:sandboxes, "Sandboxes", "/index"},
    {:leaderboard, "Leaderboard", "/index/leaderboard"},
    {:technologies, "Technologies", "/technologies"},
    {:people, "People", "/people"},
    {:records, "Records", "/records"}
  ]

  attr :current, :atom, required: true, values: Enum.map(@index_sections, &elem(&1, 0))

  def index_nav(assigns) do
    assigns = assign(assigns, :sections, @index_sections)

    ~H"""
    <nav class="tabs index-nav" aria-label="Index">
      <a
        :for={{key, label, href} <- @sections}
        href={href}
        aria-current={key == @current && "page"}
      >
        {label}
      </a>
    </nav>
    """
  end

  attr :page, :integer, required: true
  attr :has_next, :boolean, required: true
  attr :path, :string, required: true
  attr :params, :map, default: %{}
  attr :previous_label, :string, default: "Previous"
  attr :next_label, :string, default: "Next"

  def pagination(assigns) do
    ~H"""
    <nav :if={@page > 1 or @has_next} class="pagination" aria-label="Pages">
      <.link_button
        :if={@page > 1}
        href={page_href(@path, @params, @page - 1)}
        variant="quiet"
        rel="prev"
      >
        <.icon name="arrow-left" /> {@previous_label}
      </.link_button>
      <span class="muted">Page {@page}</span>
      <.link_button :if={@has_next} href={page_href(@path, @params, @page + 1)} rel="next">
        {@next_label} <.icon name="arrow-right" />
      </.link_button>
    </nav>
    """
  end

  defp page_href(path, params, 1), do: query_href(path, Map.delete(params, "page"))
  defp page_href(path, params, page), do: query_href(path, Map.put(params, "page", page))

  defp query_href(path, params) when map_size(params) == 0, do: path
  defp query_href(path, params), do: path <> "?" <> URI.encode_query(params)

  attr :at, :any, required: true
  attr :class, :string, default: nil

  def date(assigns) do
    ~H"""
    <time :if={@at} datetime={iso_datetime(@at)} class={@class}>{format_date(@at)}</time>
    """
  end

  defp iso_datetime(%DateTime{} = at), do: DateTime.to_iso8601(at)
  defp iso_datetime(%NaiveDateTime{} = at), do: NaiveDateTime.to_iso8601(at)
  defp iso_datetime(%Date{} = at), do: Date.to_iso8601(at)

  def format_date(%Date{} = at), do: Calendar.strftime(at, "%-d %b %Y")
  def format_date(%DateTime{} = at), do: at |> DateTime.to_date() |> format_date()
  def format_date(%NaiveDateTime{} = at), do: at |> NaiveDateTime.to_date() |> format_date()
end
