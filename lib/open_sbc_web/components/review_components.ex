defmodule OpenSbcWeb.ReviewComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Reviews.Domain.{RatingSummary, Review, ReviewFilter, ReviewPolicy, ReviewText}
  alias OpenSbcWeb.{Markdown, MediaUrls}

  @sort_options [
    {:helpful, "Most helpful"},
    {:newest, "Newest"},
    {:oldest, "Oldest"},
    {:highest, "Highest rated"},
    {:lowest, "Lowest rated"}
  ]

  attr :value, :any, required: true
  attr :size, :string, default: nil, values: [nil, "large"]

  def review_stars(assigns) do
    assigns =
      assign(assigns,
        label: "#{format_rating(assigns.value)} out of 5 stars",
        fill: format_fill(assigns.value)
      )

    ~H"""
    <span class={["stars", @size && "stars--#{@size}"]} role="img" aria-label={@label}>
      <span class="stars__track" style={"--rating: #{@fill}"}>
        <span class="stars__fill"></span>
      </span>
    </span>
    """
  end

  attr :summary, RatingSummary, required: true

  def rating_summary(assigns) do
    ~H"""
    <section class="card review-summary" aria-labelledby="rating-summary-heading">
      <h2 id="rating-summary-heading" class="review-summary__heading">Ratings</h2>
      <div :if={@summary.rating_count > 0} class="review-summary__score">
        <span class="review-summary__average">{format_average(@summary.average)}</span>
        <div class="stack stack--tight">
          <.review_stars value={@summary.average} />
          <span class="muted">{count_label(@summary.rating_count, "rating", "ratings")}</span>
        </div>
      </div>
      <p :if={@summary.rating_count == 0} class="muted">No ratings yet</p>
      <ol :if={@summary.rating_count > 0} class="review-distribution">
        <li :for={star <- RatingSummary.stars()} class="review-distribution__row">
          <span class="review-distribution__label" aria-hidden="true">
            {star} <.icon name="star" class="icon--small" />
          </span>
          <span class="review-distribution__bar" aria-hidden="true">
            <span style={"width: #{RatingSummary.share(@summary, star)}%"}></span>
          </span>
          <span class="review-distribution__count numeric muted" aria-hidden="true">
            {RatingSummary.count(@summary, star)}
          </span>
          <span class="visually-hidden">
            {count_label(star, "star", "stars")}: {count_label(
              RatingSummary.count(@summary, star),
              "rating",
              "ratings"
            )}
          </span>
        </li>
      </ol>
    </section>
    """
  end

  attr :form, Phoenix.HTML.Form, required: true
  attr :action, :string, required: true
  attr :notice, :string, default: nil
  attr :submit_label, :string, required: true

  def review_form(assigns) do
    ~H"""
    <.form for={@form} action={@action} method="put" class="form review-form">
      <.notice :if={@notice} tone="danger" icon="alert">
        <p>{@notice}</p>
      </.notice>
      <fieldset class="review-rating">
        <legend class="field__label">Your rating</legend>
        <div class="review-rating__options">
          <label :for={star <- [1, 2, 3, 4, 5]} class="review-rating__option">
            <input
              type="radio"
              name={@form[:rating].name}
              value={star}
              checked={selected_rating?(@form[:rating].value, star)}
              required
            />
            <span>
              {star} <.icon name="star" class="icon--small" />
              <span class="visually-hidden">{if star == 1, do: "star", else: "stars"}</span>
            </span>
          </label>
        </div>
        <p :for={message <- field_messages(@form[:rating])} class="field__error">
          <.icon name="alert" class="icon--small" />
          {message}
        </p>
      </fieldset>
      <.input field={@form[:title]} label="Title" maxlength="100" minlength="3" required />
      <.input
        field={@form[:body]}
        type="textarea"
        label="Review"
        hint="Between 20 and 5,000 characters. Markdown works for bold, italics, lists and links."
        rows="8"
        minlength="20"
        maxlength="5000"
        required
      />
      <.input
        field={@form[:pros]}
        type="textarea"
        label="Pros"
        hint="One point per line."
        rows="3"
        maxlength="2000"
        optional
      />
      <.input
        field={@form[:cons]}
        type="textarea"
        label="Cons"
        hint="One point per line."
        rows="3"
        maxlength="2000"
        optional
      />
      <.input
        field={@form[:personal_experience]}
        type="textarea"
        label="Your experience"
        hint="How long you have played, what you do there, or anything else that puts your review in context."
        rows="4"
        maxlength="3000"
        optional
      />
      <.human_check />
      <div class="form__actions">
        <.button type="submit" variant="primary">{@submit_label}</.button>
      </div>
    </.form>
    """
  end

  attr :action, :string, required: true

  def delete_own_review(assigns) do
    ~H"""
    <details class="review-disclosure">
      <summary>Delete your review</summary>
      <div class="stack stack--tight">
        <p class="muted">This removes your rating, your review and its helpful votes.</p>
        <div>
          <.action_button action={@action} method="delete" variant="danger" size="small">
            <.icon name="trash" class="icon--small" /> Delete review
          </.action_button>
        </div>
      </div>
    </details>
    """
  end

  attr :review, Review, required: true
  attr :form, Phoenix.HTML.Form, required: true
  attr :action, :string, required: true
  attr :notice, :string, default: nil
  attr :open, :boolean, default: false

  def own_review(assigns) do
    ~H"""
    <section id="your-review" class="card review-own" aria-labelledby="your-review-heading">
      <h2 id="your-review-heading" class="review-own__heading">Your review</h2>
      <div class="cluster cluster--tight">
        <.review_stars value={@review.rating} />
        <.date at={@review.written_at} class="subtle" />
      </div>
      <p :if={@review.title} class="review-own__title">{@review.title}</p>
      <details class="review-disclosure" open={@open}>
        <summary>Edit your review</summary>
        <.review_form form={@form} action={@action} notice={@notice} submit_label="Save changes" />
      </details>
      <.delete_own_review action={@action} />
    </section>
    """
  end

  attr :review, Review, required: true
  attr :viewer, :any, default: nil
  attr :can_respond, :boolean, default: false
  attr :return_to, :string, required: true

  def review_card(assigns) do
    review = assigns.review

    assigns =
      assign(assigns,
        pros: ReviewText.points(review.pros),
        cons: ReviewText.points(review.cons),
        can_vote: ReviewPolicy.can_vote?(review, assigns.viewer && assigns.viewer.id)
      )

    ~H"""
    <article id={"review-#{@review.id}"} class="card review-card">
      <header class="review-card__header">
        <a href={~p"/users/#{@review.author.username}"} class="review-card__author">
          <.avatar
            name={Review.person_name(@review.author)}
            src={MediaUrls.url(@review.author.avatar_file)}
            size="small"
          />
          <span>{Review.person_name(@review.author)}</span>
        </a>
        <div class="cluster cluster--tight">
          <.badge :if={@review.featured} tone="accent">Featured</.badge>
          <.review_stars value={@review.rating} />
          <.date at={@review.written_at} class="subtle" />
        </div>
      </header>
      <h3 :if={@review.title} class="review-card__title">{@review.title}</h3>
      <div class="prose review-prose">{Markdown.to_html(@review.body)}</div>
      <div :if={@pros != [] or @cons != []} class="review-card__points">
        <.review_points :if={@pros != []} title="Pros" points={@pros} tone="pros" />
        <.review_points :if={@cons != []} title="Cons" points={@cons} tone="cons" />
      </div>
      <div :if={@review.personal_experience} class="stack stack--tight">
        <h4 class="review-card__subheading">Personal experience</h4>
        <div class="prose review-prose">{Markdown.to_html(@review.personal_experience)}</div>
      </div>
      <div
        :if={@review.helpful_count > 0 or @can_vote}
        class="review-card__footer"
      >
        <span :if={@review.helpful_count > 0} class="muted">
          {helpful_label(@review.helpful_count)}
        </span>
        <.action_button
          :if={@can_vote and not @review.viewer_voted}
          action={~p"/reviews/#{@review.id}/vote"}
          params={%{"return_to" => @return_to}}
          variant="quiet"
          size="small"
        >
          <.icon name="thumbs-up" class="icon--small" /> Helpful
        </.action_button>
        <.action_button
          :if={@can_vote and @review.viewer_voted}
          action={~p"/reviews/#{@review.id}/vote"}
          method="delete"
          params={%{"return_to" => @return_to}}
          size="small"
          aria-pressed="true"
        >
          <.icon name="check" class="icon--small" /> You found this helpful
        </.action_button>
      </div>
      <.owner_response :if={@review.owner_response} review={@review} />
      <.response_editor :if={@can_respond} review={@review} return_to={@return_to} />
      <div :if={OpenSbc.Accounts.Domain.Viewer.staff?(@viewer)} class="review-card__staff">
        <.action_button
          action={~p"/admin/reviews/#{@review.id}"}
          method="delete"
          params={%{"return_to" => @return_to}}
          variant="danger"
          size="small"
        >
          Remove review
        </.action_button>
      </div>
    </article>
    """
  end

  attr :title, :string, required: true
  attr :points, :list, required: true
  attr :tone, :string, required: true, values: ["pros", "cons"]

  def review_points(assigns) do
    ~H"""
    <div class={["review-points", "review-points--#{@tone}"]}>
      <h4 class="review-card__subheading">{@title}</h4>
      <ul>
        <li :for={point <- @points}>{Markdown.to_html(point)}</li>
      </ul>
    </div>
    """
  end

  attr :review, Review, required: true

  def owner_response(assigns) do
    assigns = assign(assigns, :response, assigns.review.owner_response)

    ~H"""
    <section class="review-response" aria-label="Response from the owner">
      <div :if={@response.author} class="cluster cluster--tight">
        <.avatar
          name={Review.person_name(@response.author)}
          src={MediaUrls.url(@response.author.avatar_file)}
          size="small"
        />
        <strong>{Review.person_name(@response.author)}</strong>
        <.badge>Owner</.badge>
        <.date at={@response.at} class="subtle" />
      </div>
      <div :if={!@response.author} class="cluster cluster--tight">
        <strong>Response from the owner</strong>
        <.date at={@response.at} class="subtle" />
      </div>
      <div class="prose prose--compact review-prose">{Markdown.to_html(@response.body)}</div>
      <p :if={Review.edited_after_response?(@review)} class="subtle">
        The review was edited after this response.
      </p>
    </section>
    """
  end

  attr :review, Review, required: true
  attr :return_to, :string, required: true

  def response_editor(assigns) do
    assigns = assign(assigns, :form, response_form_for(assigns.review))

    ~H"""
    <details class="review-disclosure">
      <summary>
        {if @review.owner_response, do: "Edit your response", else: "Respond as the owner"}
      </summary>
      <div class="stack">
        <.response_form review={@review} form={@form} return_to={@return_to} />
        <div :if={@review.owner_response}>
          <.action_button
            action={~p"/reviews/#{@review.id}/response"}
            method="delete"
            params={%{"return_to" => @return_to}}
            variant="danger"
            size="small"
          >
            Delete response
          </.action_button>
        </div>
      </div>
    </details>
    """
  end

  attr :review, Review, required: true
  attr :form, Phoenix.HTML.Form, required: true
  attr :return_to, :string, required: true

  def response_form(assigns) do
    ~H"""
    <.form for={@form} action={~p"/reviews/#{@review.id}/response"} method="put" class="form">
      <input type="hidden" name="return_to" value={@return_to} />
      <.input
        field={@form[:body]}
        id={"response-#{@review.id}"}
        type="textarea"
        label="Your response"
        hint="Shown under the review with your name. Markdown works here."
        rows="4"
        maxlength="3000"
        required
      />
      <div class="form__actions">
        <.button type="submit" variant="primary" size="small">Save response</.button>
      </div>
    </.form>
    """
  end

  attr :filter, ReviewFilter, required: true
  attr :path, :string, required: true

  def review_filters(assigns) do
    assigns =
      assign(assigns,
        sort_options: @sort_options,
        changed: ReviewFilter.filtered?(assigns.filter) or assigns.filter.sort != :helpful
      )

    ~H"""
    <form action={@path} method="get" class="review-filters" role="search" aria-label="Reviews">
      <div class="search review-filters__search">
        <.icon name="search" />
        <label for="review-search" class="visually-hidden">Search reviews</label>
        <input
          id="review-search"
          type="search"
          name="q"
          value={@filter.query}
          maxlength="100"
          placeholder="Search reviews"
          class="input"
        />
      </div>
      <label for="review-stars" class="visually-hidden">Rating</label>
      <select id="review-stars" name="stars" class="select review-filters__select">
        <option value="all">All ratings</option>
        <option :for={star <- [5, 4, 3, 2, 1]} value={star} selected={@filter.stars == star}>
          {count_label(star, "star", "stars")}
        </option>
      </select>
      <label for="review-sort" class="visually-hidden">Order</label>
      <select id="review-sort" name="sort" class="select review-filters__select">
        <option
          :for={{key, label} <- @sort_options}
          value={Atom.to_string(key)}
          selected={@filter.sort == key}
        >
          {label}
        </option>
      </select>
      <.button type="submit">Apply</.button>
      <a :if={@changed} href={@path} class="review-filters__clear">Clear</a>
    </form>
    """
  end

  attr :filter, ReviewFilter, required: true
  attr :path, :string, required: true
  attr :has_featured, :boolean, default: false

  def reviews_empty(assigns) do
    assigns = assign(assigns, :filtered, ReviewFilter.filtered?(assigns.filter))

    ~H"""
    <.empty_state :if={@filtered} title="No reviews match your search">
      <p>Try other words or another rating.</p>
      <:action>
        <.link_button href={@path}>Show all reviews</.link_button>
      </:action>
    </.empty_state>
    <.empty_state :if={!@filtered and @filter.page > 1} title="There are no more reviews">
      <:action>
        <.link_button href={@path}>Back to the first page</.link_button>
      </:action>
    </.empty_state>
    <.empty_state
      :if={!@filtered and @filter.page == 1 and !@has_featured}
      title="No written reviews yet"
    />
    """
  end

  attr :sandbox, SandboxSummary, required: true

  def embed_snippet(assigns) do
    assigns = assign(assigns, :code, embed_code(assigns.sandbox))

    ~H"""
    <div class="card review-embed">
      <details class="review-disclosure">
        <summary>Show these reviews on your website</summary>
        <div class="stack stack--tight">
          <label for="review-embed-code" class="field__label">Code to paste into your page</label>
          <textarea id="review-embed-code" class="textarea review-embed__code" rows="5" readonly>{@code}</textarea>
          <p class="field__hint">
            Add ?theme=light to the address for a light background, or ?limit=5 to show more reviews, up to 10. Use both as ?theme=light&amp;limit=5.
          </p>
        </div>
      </details>
    </div>
    """
  end

  @spec format_average(number() | nil) :: String.t()
  def format_average(nil), do: "0.0"
  def format_average(value), do: :erlang.float_to_binary(value * 1.0, decimals: 1)

  @spec count_label(non_neg_integer(), String.t(), String.t()) :: String.t()
  def count_label(1, singular, _plural), do: "1 #{singular}"
  def count_label(count, _singular, plural), do: "#{count} #{plural}"

  defp format_rating(value) when is_integer(value), do: Integer.to_string(value)
  defp format_rating(value) when is_float(value), do: format_average(value)
  defp format_rating(_value), do: "0"

  defp format_fill(value) when is_integer(value), do: Integer.to_string(value)
  defp format_fill(value) when is_float(value), do: :erlang.float_to_binary(value, decimals: 2)
  defp format_fill(_value), do: "0"

  defp helpful_label(1), do: "1 person found this helpful"
  defp helpful_label(count), do: "#{count} people found this helpful"

  defp selected_rating?(value, star), do: to_string(value) == Integer.to_string(star)

  defp field_messages(%Phoenix.HTML.FormField{errors: errors}),
    do: Enum.map(errors, fn {message, _options} -> message end)

  defp response_form_for(%Review{owner_response: %{body: body}}),
    do: to_form(%{"body" => body}, as: "response")

  defp response_form_for(%Review{}), do: to_form(%{"body" => ""}, as: "response")

  defp embed_code(%SandboxSummary{} = sandbox) do
    source = url(~p"/embed/reviews/#{sandbox.id}")
    title = sandbox.name |> Phoenix.HTML.html_escape() |> Phoenix.HTML.safe_to_string()

    ~s(<iframe src="#{source}" title="#{title} reviews on OpenSBC" width="100%" height="420" style="border:0" loading="lazy"></iframe>)
  end
end
