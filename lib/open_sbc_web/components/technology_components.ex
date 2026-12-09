defmodule OpenSbcWeb.TechnologyComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Technologies.Domain.{EngineStatistics, Ranking}
  alias OpenSbcWeb.MediaUrls

  @icon_directory Path.expand("../../../priv/static/images/technologies", __DIR__)

  static_icon_files =
    case File.ls(@icon_directory) do
      {:ok, files} -> files |> Enum.filter(&String.ends_with?(&1, ".svg")) |> Enum.sort()
      {:error, _reason} -> []
    end

  for file <- static_icon_files do
    @external_resource Path.join(@icon_directory, file)
  end

  @static_icon_slugs MapSet.new(static_icon_files, &Path.rootname/1)
  @static_icon_listing :erlang.md5(Enum.join(static_icon_files, "\n"))

  @brand_colours %{
    "c" => "A8B9CC",
    "c-plus-plus" => "00599C",
    "kotlin" => "7F52FF",
    "swift" => "F05138",
    "rust" => "000000",
    "go" => "00ADD8",
    "zig" => "F7A41D",
    "nim" => "FFE953",
    "python" => "3776AB",
    "ruby" => "CC342D",
    "php" => "777BB4",
    "perl" => "0073A1",
    "lua" => "000080",
    "luau" => "00A2FF",
    "javascript" => "F7DF1E",
    "typescript" => "3178C6",
    "dart" => "0175C2",
    "haxe" => "EA8220",
    "elixir" => "4B275F",
    "scala" => "DC322F",
    "webassembly" => "654FF0",
    "shell" => "4EAA25",
    "html" => "E34F26",
    "css" => "663399",
    "sass" => "CC6699",
    "tailwind-css" => "06B6D4",
    "bootstrap" => "7952B3",
    "react" => "61DAFB",
    "preact" => "673AB8",
    "vue-js" => "4FC08D",
    "svelte" => "FF3E00",
    "angular" => "0F0F11",
    "solidjs" => "2C4F7C",
    "next-js" => "000000",
    "nuxt" => "00DC82",
    "astro" => "BC52EE",
    "htmx" => "3366CC",
    "alpine-js" => "8BC0D0",
    "jquery" => "0769AD",
    "vite" => "9135FF",
    "webpack" => "8DD6F9",
    "esbuild" => "FFCF00",
    "node-js" => "5FA04E",
    "bun" => "000000",
    "express" => "0A0A0A",
    "fastify" => "000000",
    "nestjs" => "E0234E",
    "django" => "092E20",
    "flask" => "3BABC3",
    "fastapi" => "009688",
    "laravel" => "FF2D20",
    "ruby-on-rails" => "D30001",
    "spring" => "6DB33F",
    "phoenix" => "FD4F00",
    "gin" => "008ECF",
    "dotnet" => "512BD4",
    "mysql" => "4479A1",
    "mariadb" => "003545",
    "postgresql" => "4169E1",
    "sqlite" => "003B57",
    "mongodb" => "47A248",
    "redis" => "FF4438",
    "elasticsearch" => "005571",
    "apache-cassandra" => "1287B1",
    "clickhouse" => "FFCC01",
    "supabase" => "3FCF8E",
    "firebase" => "DD2C00",
    "prisma" => "2D3748",
    "opengl" => "5586A4",
    "vulkan" => "A41E22",
    "webgl" => "990000",
    "webgpu" => "005A9C",
    "three-js" => "000000",
    "babylon-js" => "BB464B",
    "unity" => "FFFFFF",
    "unreal-engine" => "0E1128",
    "godot" => "478CBF",
    "bevy" => "232326",
    "blender" => "E87D0D",
    "figma" => "F24E1E",
    "electron" => "47848F",
    "tauri" => "24C8D8",
    "qt" => "41CD52",
    "gtk" => "7FE719",
    "flutter" => "02569B",
    "macos" => "000000",
    "linux" => "FCC624",
    "android" => "3DDC84",
    "ios" => "000000",
    "steam" => "000000",
    "docker" => "2496ED",
    "kubernetes" => "326CE5",
    "nginx" => "009639",
    "apache-http-server" => "D22128",
    "caddy" => "1F88C0",
    "cloudflare" => "F38020",
    "google-cloud" => "4285F4",
    "vercel" => "000000",
    "netlify" => "00C7B7",
    "railway" => "0B0D0E",
    "fly-io" => "24175B",
    "digitalocean" => "0080FF",
    "terraform" => "844FBA",
    "ansible" => "EE0000",
    "ubuntu" => "E95420",
    "debian" => "A81D33",
    "alpine-linux" => "0D597F",
    "nixos" => "5277C3",
    "proxmox" => "E57000",
    "rabbitmq" => "FF6600",
    "apache-kafka" => "231F20",
    "nats" => "27AAE1",
    "grafana" => "F46800",
    "prometheus" => "E6522C",
    "sentry" => "362D59",
    "graphql" => "E10098",
    "webrtc" => "333333",
    "socket-io" => "010101",
    "json" => "000000",
    "openapi" => "6BA539",
    "git" => "F03C2E",
    "github-actions" => "2088FF",
    "gitlab-ci" => "FC6D26",
    "jenkins" => "D24939",
    "jetbrains" => "000000",
    "vitest" => "00FF74",
    "jest" => "C21325",
    "eslint" => "4B32C3",
    "prettier" => "F7B93E",
    "storybook" => "FF4785",
    "npm" => "CB3837",
    "pnpm" => "F69220",
    "yarn" => "2C8EBB"
  }

  linear_channel = fn value ->
    channel = value / 255
    if channel <= 0.03928, do: channel / 12.92, else: :math.pow((channel + 0.055) / 1.055, 2.4)
  end

  @mask_colours Map.new(@brand_colours, fn {slug, hex} ->
                  <<red, green, blue>> = Base.decode16!(hex)

                  luminance =
                    0.2126 * linear_channel.(red) + 0.7152 * linear_channel.(green) +
                      0.0722 * linear_channel.(blue)

                  {slug, if(luminance < 0.03 or luminance > 0.85, do: nil, else: "#" <> hex)}
                end)

  @top_rows 5
  @max_axis_labels 6

  def __mix_recompile__? do
    current =
      case File.ls(@icon_directory) do
        {:ok, files} -> files |> Enum.filter(&String.ends_with?(&1, ".svg")) |> Enum.sort()
        {:error, _reason} -> []
      end

    :erlang.md5(Enum.join(current, "\n")) != @static_icon_listing
  end

  attr :technology, :map, required: true
  attr :size, :string, default: nil, values: [nil, "large"]

  def technology_icon(assigns) do
    {kind, url, colour} = icon_source(assigns.technology)
    assigns = assign(assigns, kind: kind, url: url, colour: colour)

    ~H"""
    <span :if={@kind == :image} class={["technologies-icon", @size && "technologies-icon--#{@size}"]}>
      <img src={@url} alt="" loading="lazy" decoding="async" />
    </span>
    <span
      :if={@kind == :mask}
      class={["technologies-icon technologies-icon--mask", @size && "technologies-icon--#{@size}"]}
      style={mask_style(@url, @colour)}
      aria-hidden="true"
    ></span>
    <span
      :if={@kind == :letter}
      class={["technologies-icon technologies-icon--letter", @size && "technologies-icon--#{@size}"]}
      aria-hidden="true"
    >
      {initial(@technology.name)}
    </span>
    """
  end

  attr :technology, :map, required: true

  def technology_chip(assigns) do
    ~H"""
    <a class="tag" href={technology_path(@technology.slug)}>
      <.technology_icon technology={@technology} />
      <span>{@technology.name}</span>
    </a>
    """
  end

  attr :technologies, :list, required: true
  attr :total, :integer, required: true
  attr :describe, :atom, required: true, values: [:share, :count, :shared]
  attr :start, :integer, default: nil

  def ranking_list(assigns) do
    ~H"""
    <ol class="technologies-ranking" start={@start}>
      <li :for={technology <- @technologies}>
        <a class="technologies-ranking__row" href={technology_path(technology.slug)}>
          <.technology_icon technology={technology} />
          <span class="technologies-ranking__name">{technology.name}</span>
          <span class="technologies-ranking__value numeric">
            {ranking_value(@describe, technology.platform_count, @total)}<span class="visually-hidden">{ranking_description(
              @describe,
              technology.platform_count,
              @total
            )}</span>
          </span>
          <span class="technologies-ranking__bar" aria-hidden="true">
            <span style={"width: #{Ranking.share_percent(technology.platform_count, @total)}%"}></span>
          </span>
        </a>
      </li>
    </ol>
    """
  end

  attr :groups, :list, required: true
  attr :total, :integer, required: true
  attr :mode, :atom, required: true, values: [:share, :count]
  attr :show_all, :boolean, default: false

  def category_groups(assigns) do
    ~H"""
    <section
      :for={group <- @groups}
      class="stack technologies-group"
      aria-labelledby={"group-#{group.key}"}
    >
      <h3 id={"group-#{group.key}"}>{group.label}</h3>
      <div class="grid">
        <.category_card
          :for={category <- group.categories}
          category={category}
          total={@total}
          mode={@mode}
          show_all={@show_all}
        />
      </div>
    </section>
    """
  end

  attr :category, :map, required: true
  attr :total, :integer, required: true
  attr :mode, :atom, required: true, values: [:share, :count]
  attr :show_all, :boolean, default: false

  def category_card(assigns) do
    {top, rest} =
      if assigns.show_all,
        do: {assigns.category.technologies, []},
        else: Enum.split(assigns.category.technologies, @top_rows)

    assigns =
      assign(assigns,
        top: top,
        rest: rest,
        title: category_title(assigns.category),
        anchor: "category-" <> assigns.category.key,
        start_of_rest: @top_rows + 1
      )

    ~H"""
    <section class="card technologies-category" id={@anchor} aria-labelledby={@anchor <> "-title"}>
      <header class="cluster cluster--spread">
        <h4 id={@anchor <> "-title"}>{@title}</h4>
        <span class="subtle" aria-hidden="true">
          {if @mode == :share, do: "Share of sandboxes", else: "Sandboxes"}
        </span>
      </header>
      <.ranking_list technologies={@top} total={@total} describe={@mode} />
      <details :if={@rest != []} class="technologies-disclosure">
        <summary>
          Show {length(@rest)} more<span class="visually-hidden"> in {@title}</span>
        </summary>
        <.ranking_list technologies={@rest} total={@total} describe={@mode} start={@start_of_rest} />
      </details>
      <.chart_table
        caption={"#{@title}, sandboxes using each technology"}
        columns={["Technology", "Sandboxes", "Share of sandboxes"]}
        rows={
          Enum.map(@category.technologies, fn technology ->
            [
              technology.name,
              technology.platform_count,
              percent_text(Ranking.share_percent(technology.platform_count, @total))
            ]
          end)
        }
      />
    </section>
    """
  end

  attr :caption, :string, required: true
  attr :columns, :list, required: true
  attr :rows, :list, required: true

  def chart_table(assigns) do
    ~H"""
    <details class="technologies-disclosure">
      <summary>Show the numbers<span class="visually-hidden"> for {@caption}</span></summary>
      <div class="table-wrap">
        <table class="table">
          <caption class="visually-hidden">{@caption}</caption>
          <thead>
            <tr>
              <th
                :for={{column, index} <- Enum.with_index(@columns)}
                scope="col"
                class={index > 0 && "numeric"}
              >
                {column}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr :for={[first | cells] <- @rows}>
              <th scope="row">{first}</th>
              <td :for={cell <- cells} class="numeric">{cell}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </details>
    """
  end

  @donut_radius 70
  @donut_gap 2.5

  attr :share, :map, required: true
  attr :sandboxes, :integer, required: true

  def usage_donut(assigns) do
    circumference = 2 * :math.pi() * @donut_radius

    {segments, _offset} =
      Enum.map_reduce(assigns.share.parts, 0.0, fn part, offset ->
        length = part.share / 100 * circumference
        dash = max(length - @donut_gap, 0.5)

        {Map.merge(part, %{dash: dash, rest: circumference - dash, offset: -offset}),
         offset + length}
      end)

    assigns = assign(assigns, segments: segments, radius: @donut_radius)

    ~H"""
    <figure class="technologies-donut">
      <div class="technologies-donut__chart">
        <svg viewBox="0 0 200 200" role="img" aria-label={usage_summary(@share)}>
          <g transform="rotate(-90 100 100)">
            <circle
              cx="100"
              cy="100"
              r={@radius}
              class="technologies-donut__track"
            />
            <circle
              :for={segment <- @segments}
              cx="100"
              cy="100"
              r={@radius}
              class={["technologies-donut__slice", slot_class(segment.slot)]}
              stroke-dasharray={"#{segment.dash} #{segment.rest}"}
              stroke-dashoffset={segment.offset}
            >
              <title>
                {segment.name}: {percent_text(segment.share)}, {sandbox_count_text(
                  segment.platform_count
                )}
              </title>
            </circle>
          </g>
        </svg>
        <div class="technologies-donut__centre" aria-hidden="true">
          <span class="technologies-donut__total numeric">{@sandboxes}</span>
          <span class="technologies-donut__unit">sandboxes</span>
        </div>
      </div>
      <ol class="technologies-donut__legend">
        <li :for={part <- @share.parts}>
          <span class={["technologies-legend__swatch", slot_class(part.slot)]} aria-hidden="true"></span>
          <.technology_icon :if={part.slug} technology={part} />
          <span :if={!part.slug} class="technologies-icon" aria-hidden="true"></span>
          <a :if={part.slug} href={technology_path(part.slug)} class="technologies-donut__name">
            {part.name}
          </a>
          <span :if={!part.slug} class="technologies-donut__name">{part.name}</span>
          <span class="technologies-donut__value numeric">{percent_text(part.share)}</span>
        </li>
      </ol>
      <.chart_table
        caption="Share of recorded technology use"
        columns={["Technology", "Sandboxes", "Share"]}
        rows={Enum.map(@share.parts, &[&1.name, &1.platform_count, percent_text(&1.share)])}
      />
    </figure>
    """
  end

  defp usage_summary(%{parts: parts}) do
    parts
    |> Enum.map_join(", ", &"#{&1.name} #{percent_text(&1.share)}")
    |> then(&("Share of recorded technology use: " <> &1))
  end

  attr :share, :map, required: true

  def engine_share(assigns) do
    ~H"""
    <figure class="stack technologies-share">
      <div class="technologies-share__bar" role="img" aria-label={engine_summary(@share)}>
        <span
          :for={part <- @share.parts}
          class={["technologies-share__part", slot_class(part.slot)]}
          style={"flex-grow: #{part.platform_count}"}
          title={"#{part.label}: #{sandbox_count_text(part.platform_count)}, #{percent_text(part.share)}"}
        ></span>
      </div>
      <ul class="technologies-legend">
        <li :for={part <- @share.parts}>
          <span class={["technologies-legend__swatch", slot_class(part.slot)]} aria-hidden="true"></span>
          <a :if={part.slug} href={technology_path(part.slug)}>{part.label}</a>
          <span :if={!part.slug}>{part.label}</span>
          <span class="technologies-legend__value numeric">
            {part.platform_count} · {percent_text(part.share)}
          </span>
        </li>
      </ul>
      <.chart_table
        caption="Engine market share"
        columns={["Engine", "Sandboxes", "Share"]}
        rows={
          Enum.map(@share.parts, fn part ->
            [engine_part_name(part), part.platform_count, percent_text(part.share)]
          end)
        }
      />
    </figure>
    """
  end

  attr :chart, :map, required: true

  def adoption_chart(assigns) do
    %{quarters: quarters, series: series} = assigns.chart
    highest = series |> Enum.flat_map(& &1.values) |> Enum.max(fn -> 0 end)
    ticks = EngineStatistics.axis_ticks(highest)
    top = List.last(ticks)
    count = length(quarters)
    label_step = ceil(count / @max_axis_labels)

    columns =
      quarters
      |> Enum.with_index()
      |> Enum.map(fn {quarter, index} ->
        %{
          label: if(rem(count - 1 - index, label_step) == 0, do: quarter),
          bars:
            Enum.map(series, fn line ->
              %{slot: line.slot, height: height_percent(Enum.at(line.values, index), top)}
            end)
        }
      end)

    assigns =
      assign(assigns,
        ticks: Enum.map(ticks, &%{value: &1, bottom: height_percent(&1, top)}),
        columns: columns,
        count: count
      )

    ~H"""
    <figure class="stack technologies-adoption">
      <div
        class="technologies-columns"
        style={"--quarters: #{@count}"}
        role="img"
        aria-label={adoption_summary(@chart)}
      >
        <div class="technologies-columns__axis" aria-hidden="true">
          <span :for={tick <- @ticks} style={"bottom: #{tick.bottom}%"}>{tick.value}</span>
        </div>
        <div class="technologies-columns__plot" aria-hidden="true">
          <span
            :for={tick <- @ticks}
            class="technologies-columns__grid"
            style={"bottom: #{tick.bottom}%"}
          ></span>
          <div :for={column <- @columns} class="technologies-columns__quarter">
            <span
              :for={bar <- column.bars}
              class={["technologies-columns__bar", slot_class(bar.slot)]}
              style={"height: #{bar.height}%"}
            ></span>
          </div>
        </div>
        <div class="technologies-columns__labels" aria-hidden="true">
          <span :for={column <- @columns}>{column.label}</span>
        </div>
      </div>
      <ul class="technologies-legend">
        <li :for={line <- @chart.series}>
          <span class={["technologies-legend__swatch", slot_class(line.slot)]} aria-hidden="true"></span>
          <a href={technology_path(line.slug)}>{line.label}</a>
          <span class="technologies-legend__value numeric">{List.last(line.values)}</span>
        </li>
      </ul>
      <.chart_table
        caption="Engine adoption by quarter"
        columns={["Quarter" | Enum.map(@chart.series, & &1.label)]}
        rows={
          @chart.quarters
          |> Enum.with_index()
          |> Enum.map(fn {quarter, index} ->
            [quarter | Enum.map(@chart.series, &Enum.at(&1.values, index))]
          end)
        }
      />
    </figure>
    """
  end

  def technology_path(slug), do: ~p"/technologies/#{slug}"

  def percent_text(share), do: "#{round(share)}%"

  def sandbox_count_text(1), do: "1 sandbox"
  def sandbox_count_text(count), do: "#{count} sandboxes"

  def technology_count_text(1), do: "1 technology"
  def technology_count_text(count), do: "#{count} technologies"

  def number_text(value) when is_integer(value), do: Integer.to_string(value)

  def number_text(value) when is_float(value) do
    if value == Float.round(value),
      do: value |> trunc() |> Integer.to_string(),
      else: :erlang.float_to_binary(value, decimals: 1)
  end

  defp icon_source(%{icon_file: file}) when is_binary(file),
    do: {:image, MediaUrls.url(file), nil}

  defp icon_source(%{slug: slug}) do
    if MapSet.member?(@static_icon_slugs, slug) do
      url =
        Phoenix.VerifiedRoutes.static_path(
          OpenSbcWeb.Endpoint,
          "/images/technologies/" <> slug <> ".svg"
        )

      case Map.fetch(@mask_colours, slug) do
        {:ok, colour} -> {:mask, url, colour}
        :error -> {:image, url, nil}
      end
    else
      {:letter, nil, nil}
    end
  end

  defp mask_style(url, nil), do: "--technologies-icon-url: url('#{url}')"

  defp mask_style(url, colour),
    do: "--technologies-icon-url: url('#{url}'); --technologies-icon-colour: #{colour}"

  defp initial(name) do
    name |> String.trim() |> String.first() |> Kernel.||("?") |> String.upcase()
  end

  defp ranking_value(:share, count, total), do: percent_text(Ranking.share_percent(count, total))
  defp ranking_value(_describe, count, _total), do: Integer.to_string(count)

  defp ranking_description(:share, count, total), do: " of sandboxes, #{count} of #{total}"
  defp ranking_description(:count, 1, _total), do: " sandbox"
  defp ranking_description(:count, _count, _total), do: " sandboxes"
  defp ranking_description(:shared, 1, _total), do: " shared sandbox"
  defp ranking_description(:shared, _count, _total), do: " shared sandboxes"

  defp category_title(%{key: "uncategorised"}), do: "Assigned without a category"
  defp category_title(%{name: name}), do: name

  defp slot_class(nil), do: "technologies-slot-other"
  defp slot_class(slot), do: "technologies-slot-#{slot}"

  defp engine_part_name(%{members: [_first, _second | _rest] = members, label: label}),
    do: "#{label}: #{Enum.join(members, ", ")}"

  defp engine_part_name(%{label: label}), do: label

  defp engine_summary(share) do
    parts = Enum.map_join(share.parts, ", ", &"#{&1.label} #{percent_text(&1.share)}")

    "Engine market share of #{sandbox_count_text(share.known_count)} with a known engine: #{parts}."
  end

  defp adoption_summary(%{quarters: quarters, series: series}) do
    lines = Enum.map_join(series, ", ", &"#{&1.label} #{List.last(&1.values)}")

    "Sandboxes that list each engine, counted by quarter from #{List.first(quarters)} " <>
      "to #{List.last(quarters)}: #{lines}."
  end

  defp height_percent(value, top), do: Float.round(value / top * 100, 2)
end
