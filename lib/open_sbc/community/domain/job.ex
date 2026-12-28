defmodule OpenSbc.Community.Domain.Job do
  @moduledoc false

  alias OpenSbc.Community.Domain.TextInput

  @positions [
    {"moderator", "Moderator"},
    {"administrator", "Administrator"},
    {"community_manager", "Community Manager"},
    {"developer", "Developer"},
    {"asset_creator", "Asset Creator"},
    {"frontend_developer", "Frontend Developer"},
    {"backend_developer", "Backend Developer"},
    {"render_developer", "Render Developer"},
    {"engine_developer", "Engine / Client Developer"},
    {"other", "Other"}
  ]

  @compensations [
    {"volunteer", "Volunteer / Unpaid"},
    {"paid", "Paid"},
    {"negotiable", "Compensation negotiable"}
  ]

  @statuses [{"open", "Open"}, {"paused", "Paused"}, {"closed", "Closed"}]

  @status_actions [{"open", "Reopen"}, {"paused", "Pause"}, {"closed", "Close"}]

  @max_lengths %{
    title: 200,
    custom_position: 100,
    description: 5000,
    requirements: 5000,
    additional_info: 5000,
    application_method: 3000,
    compensation_details: 500
  }

  @cooldown_seconds 600
  @earliest_deadline_year 2000
  @latest_deadline_year 2199
  @type fields :: %{
          position_type: String.t(),
          custom_position: String.t() | nil,
          title: String.t(),
          description: String.t(),
          requirements: String.t(),
          additional_info: String.t() | nil,
          application_method: String.t(),
          compensation_type: String.t(),
          compensation_details: String.t() | nil,
          deadline: Date.t() | nil,
          ats_enabled: boolean()
        }

  @spec max_length(atom()) :: pos_integer()
  def max_length(field), do: Map.fetch!(@max_lengths, field)

  @spec validate(term()) :: {:ok, fields()} | {:error, {:invalid, [TextInput.field_error()]}}
  def validate(params), do: validate(params, :on)

  def validate(params, feature_state) when is_map(params) do
    position = params["position_type"]

    TextInput.gather(
      position_type: position_type(position),
      custom_position: custom_position(position, params["custom_position"]),
      title: line(params, :title, "the job title", true),
      description: text(params, :description, "the description", true),
      requirements: text(params, :requirements, "the requirements", true),
      additional_info: text(params, :additional_info, "the extra information", false),
      application_method: application_method(params, feature_state),
      compensation_type: compensation_type(params["compensation_type"]),
      compensation_details: line(params, :compensation_details, "the pay details", false),
      deadline: deadline(params["deadline"]),
      ats_enabled: ats_enabled(params["ats_enabled"], feature_state)
    )
  end

  def validate(_params, feature_state), do: validate(%{}, feature_state)

  def ats_enabled_for?(_job, :required), do: true

  def ats_enabled_for?(job, state) when state in [:trial, :on],
    do: Map.get(job, :ats_enabled, false) == true

  def ats_enabled_for?(_job, _feature_state), do: false

  def public_application_view(job, state) do
    job = Map.put(job, :ats_enabled, ats_enabled_for?(job, state))
    if state == :required, do: Map.put(job, :application_method, ""), else: job
  end

  @spec position?(term()) :: boolean()
  def position?(value) when is_binary(value), do: List.keymember?(@positions, value, 0)
  def position?(_value), do: false

  @spec status?(term()) :: boolean()
  def status?(value) when is_binary(value), do: List.keymember?(@statuses, value, 0)
  def status?(_value), do: false

  @spec position_label(map()) :: String.t()
  def position_label(%{position_type: "other", custom_position: custom})
      when is_binary(custom) and custom != "",
      do: custom

  def position_label(%{position_type: slug}), do: label_for(@positions, slug)

  @spec compensation_label(String.t()) :: String.t()
  def compensation_label(slug), do: label_for(@compensations, slug)

  @spec status_label(String.t()) :: String.t()
  def status_label(slug), do: label_for(@statuses, slug)

  @spec position_options() :: [{String.t(), String.t()}]
  def position_options, do: Enum.map(@positions, fn {slug, label} -> {label, slug} end)

  @spec compensation_options() :: [{String.t(), String.t()}]
  def compensation_options, do: Enum.map(@compensations, fn {slug, label} -> {label, slug} end)

  @spec status_actions(String.t()) :: [{String.t(), String.t()}]
  def status_actions(current),
    do: Enum.reject(@status_actions, fn {slug, _} -> slug == current end)

  @spec position_filters(%{String.t() => non_neg_integer()}) :: [
          %{slug: String.t(), label: String.t(), count: pos_integer()}
        ]
  def position_filters(counts) when is_map(counts) do
    @positions
    |> Enum.map(fn {slug, label} ->
      %{slug: slug, label: label, count: Map.get(counts, slug, 0)}
    end)
    |> Enum.filter(&(&1.count > 0))
  end

  @spec change_status(map(), term(), DateTime.t()) ::
          {:ok, %{status: String.t(), closed_at: DateTime.t() | nil}}
          | {:error, {:invalid, [TextInput.field_error()]}}
  def change_status(%{status: current, closed_at: closed_at}, new_status, %DateTime{} = now) do
    cond do
      not status?(new_status) ->
        {:error, {:invalid, [status: "Choose open, paused or closed."]}}

      new_status == "closed" and current == "closed" ->
        {:ok, %{status: "closed", closed_at: closed_at || now}}

      new_status == "closed" ->
        {:ok, %{status: "closed", closed_at: now}}

      true ->
        {:ok, %{status: new_status, closed_at: nil}}
    end
  end

  @spec status_action(String.t()) :: String.t()
  def status_action("open"), do: "reopen_job"
  def status_action("paused"), do: "pause_job"
  def status_action("closed"), do: "close_job"

  @spec cooling_down?(DateTime.t() | nil, DateTime.t()) :: boolean()
  def cooling_down?(nil, _now), do: false

  def cooling_down?(%DateTime{} = latest, %DateTime{} = now),
    do: DateTime.diff(now, latest) < @cooldown_seconds

  @spec accepting?(map(), Date.t()) :: boolean()
  def accepting?(%{status: "open", deadline: nil}, _today), do: true

  def accepting?(%{status: "open", deadline: %Date{} = deadline}, %Date{} = today),
    do: Date.compare(deadline, today) != :lt

  def accepting?(_job, _today), do: false

  @spec employment_type(map()) :: String.t()
  def employment_type(%{compensation_type: "volunteer"}), do: "VOLUNTEER"
  def employment_type(_job), do: "OTHER"

  defp line(params, field, label, true),
    do: TextInput.required_line(params[Atom.to_string(field)], field, label, max_length(field))

  defp line(params, field, label, false),
    do: TextInput.optional_line(params[Atom.to_string(field)], field, label, max_length(field))

  defp text(params, field, label, true),
    do: TextInput.required_text(params[Atom.to_string(field)], field, label, max_length(field))

  defp text(params, field, label, false),
    do: TextInput.optional_text(params[Atom.to_string(field)], field, label, max_length(field))

  defp application_method(_params, :required), do: {:ok, ""}

  defp application_method(params, _feature_state) do
    case TextInput.optional_text(
           params["application_method"],
           :application_method,
           "additional application instructions",
           max_length(:application_method)
         ) do
      {:ok, nil} -> {:ok, ""}
      result -> result
    end
  end

  defp position_type(value) do
    if position?(value), do: {:ok, value}, else: {:error, {:position_type, "Choose a role type."}}
  end

  defp custom_position("other", raw),
    do:
      TextInput.optional_line(
        raw,
        :custom_position,
        "the role name",
        max_length(:custom_position)
      )

  defp custom_position(_position, _raw), do: {:ok, nil}

  defp compensation_type(value) when value in [nil, ""], do: {:ok, "volunteer"}

  defp compensation_type(value) do
    if is_binary(value) and List.keymember?(@compensations, value, 0),
      do: {:ok, value},
      else: {:error, {:compensation_type, "Choose how the role is paid."}}
  end

  defp deadline(value) when value in [nil, ""], do: {:ok, nil}

  defp deadline(value) when is_binary(value) and byte_size(value) <= 32 do
    case Date.from_iso8601(String.trim(value)) do
      {:ok, %Date{year: year} = date}
      when year >= @earliest_deadline_year and year <= @latest_deadline_year ->
        {:ok, date}

      _invalid ->
        deadline_error()
    end
  end

  defp deadline(_value), do: deadline_error()

  defp deadline_error,
    do: {:error, {:deadline, "Enter the closing date as a real date, for example 2027-03-31."}}

  defp ats_enabled(_value, :required), do: {:ok, true}

  defp ats_enabled(value, state) when state in [:trial, :on],
    do: {:ok, value in ["true", "1", "on", true]}

  defp ats_enabled(_value, _feature_state), do: {:ok, false}

  defp label_for(pairs, slug) do
    case List.keyfind(pairs, slug, 0) do
      {_slug, label} -> label
      nil -> slug
    end
  end
end
