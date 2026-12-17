# Signum

Short description and motivation.

## Usage

Send a notification to:

```ruby
Signum.info(user, text: "Your export is ready")          # a user: theirs alone
Signum.info(account, text: "Maintenance tonight")         # a group: the users whose pages have it among config.groups
Signum.info(:all, text: "New version")                    # every page
Signum.error(signum_key, text: "Not found")               # a key: the pages that pass it to the component
```

Also `success`, `warning` and `signal`. Each goes to the Turbo stream of whom it is for, `[user, :signals]`,
`[account, :signals]` or `[:signals, key]`, and a page subscribes only to its own: its user's, every page's, its user's
groups' and the keys it passes:

```erb
<%= render Signum::Notifications::Component.new %>                      <%# signed in %>
<%= render Signum::Notifications::Component.new([signum_key]) %>        <%# nobody signed in yet %>
```

A key for a visitor who isn't signed in yet can be a random value kept in their session. Not the session id: a new
session has none until something is stored in it, so `request.session.id` is nil on a visitor's first page.

```ruby
class ApplicationController < ActionController::Base
  helper_method :signum_key

  private

  def signum_key
    session[:signum_key] ||= SecureRandom.uuid
  end
end
```

```ruby
Signum.setup do |config|
  config.current_user = -> { Current.user }
  config.groups = -> { [Current.account].compact } # none without a user
end
```

Only the current user's own notification is theirs to show or close (`Signum::SignalController`).

Before 0.10, every notification was broadcast to one stream, `:signals`, that every page subscribed to, so each
browser received every user's (and only didn't show them).

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'signum'
```

Signum's JavaScript (its Stimulus controllers) comes with the gem and is served with importmap-rails: the engine
pins `signum`, its controllers, `@hotwired/stimulus` and `@rails/request.js` (both vendored), so the host app only
imports it in its `app/javascript/application.js`:

```js
import "signum"
```

The host app's own pins come after the engine's, so it can pin its own Stimulus or `@rails/request.js` instead. Signum
registers its controllers with `window.Stimulus` when the host app has started Stimulus that way, otherwise it starts
an application of its own. There is no npm package: a host app that bundles its JavaScript (jsbundling-rails) loads
Signum's through the import map next to its bundle, with `<%= javascript_importmap_tags "signum" %>` in the layout.

Render the notifications in the layout, see [Usage](#usage). The icons are Font Awesome classes
(`config.icons`), so the host app loads Font Awesome.

### Styles

The components are styled with Tailwind CSS and use a `primary` colour (`primary-500`) that the host app defines.

With tailwindcss-rails v4 (Tailwind CSS v4), `bin/rails tailwindcss:build` generates `app/assets/builds/tailwind/signum.css`
from the engine's `app/assets/tailwind/signum/engine.css`; import it and define the colour in
`app/assets/tailwind/application.css`:

```css
@import "tailwindcss";
@import "../builds/tailwind/signum";

@theme {
  --color-primary-500: var(--color-blue-500);
}
```

With tailwindcss-rails v3, `bin/rails tailwindcss:build` first adds Signum's files to `config/tailwind.config.js` and
imports its CSS into `app/assets/stylesheets/application.tailwind.css` (`bin/rails signum:tailwindcss:config`); define
`primary` under `theme.extend.colors` in `config/tailwind.config.js`.

## Use

In controllers, or from background jobs, basically anywhere you want you can use the following methods:

```ruby
Signum.signal(Current.user, text: "Hello world!")
Signum.info(Current.user, text: "We're still here!")
Signum.error(Current.user, text: "Houston, we have a problem!")
Signum.success(Current.user, text: "The Eagle has landed!")
```

You can make a signal sticky, keeping it on the screen until you click it away:
```ruby
s = Signum.signal(Current.user, text: "Hello World New", sticky: true, title: "Sticky")
```

You can add icons:
```ruby
s = Signum.signal(Current.user, text: "Hello World New", title: "Icon", icon:'fa-regular fa-t-rex')
```

Buttons and links:
```ruby
s = Signum.success(Current.user, text: "Hello World New", title: "Link1", buttons:[{title: "Google", url:"http://www.google.com"}, {title: "Apple", url: "http://www.apple.com"}], links:[{title: "Google", url:"http://www.google.com"}, {title: "Apple", url: "http://www.apple.com"}, {title: "Amazon", url: "http://www.amazon.com"}])
s = Signum.signal(Current.user, text: "Hello World New", title: "Link2", buttons:[{title: "Google", url:"http://www.google.com"}, {title: "Apple", url: "http://www.apple.com"}], links:[{title: "Google", url:"http://www.google.com"}, {title: "Apple", url: "http://www.apple.com"}, {title: "Amazon", url: "http://www.amazon.com"}], icon: 'fa-regular fa-t-rex')
s = Signum.signal(Current.user, text: "Hello World New", title: "Link2", buttons:[{title: "Google", url:"http://www.google.com"}, {title: "Apple", url: "http://www.apple.com"}], links:[{title: "Google", url:"http://www.google.com"}, {title: "Apple", url: "http://www.apple.com"}, {title: "Amazon", url: "http://www.amazon.com"},{title: "Google", url:"http://www.google.com"}, {title: "Apple", url: "http://www.apple.com"}, {title: "Amazon", url: "http://www.amazon.com"},{title: "Google", url:"http://www.google.com"}, {title: "Apple", url: "http://www.apple.com"}, {title: "Amazon", url: "http://www.amazon.com"}])
```

You can also show a progressbar, this is based on count and total. Setting the count to total completes the progressbar.
```ruby
s = Signum.success(Current.user, text: "Hello World New", title: "this is test title", buttons:[{title: "Google", url:"http://www.google.com"}, {title: "Apple", url: "http://www.apple.com"}], links:[{title: "Google", url:"http://www.google.com"}, {title: "Apple", url: "http://www.apple.com"}, {title: "Amazon", url: "http://www.amazon.com"}], count: 75, total: 150)
```

You can also attach attachments
```ruby
attachment = {io: File.open("notes.txt"),
              content_type: "text/plain", filename: "notes.txt"}
s = Signum.success(Current.user, text: "Hello World New", title: "this is test title", attachments: [attachment])
```

Signum returns you the signal object. You can update these signals and they will be rebroadcasted again.

### Keys

Next to using a User (or any other model) another option is to use keys instead. You could signal all users using the following:
```ruby
s = Signum.signal(:all, text: "Hello World New", title: "Icon", icon:'fa-regular fa-t-rex')
```

The key all is supported out of the box, any other key needs you to pass it in the Notifications::Component, here the `signum_key` from above:
```slim
= render(Signum::Notifications::Component.new([signum_key]))
```

### Progress

For a long operation, `Signum.progress` shows a progress balloon. It is broadcast directly to the receiver's stream,
without a record, so it shows while the operation's transaction is still open. It is never stored and has no drawer
item. The receiver is a user, a group record or a key, as for `Signum.signal` (not several at once).

```ruby
progress = Signum.progress(Current.user, text: "Importing orders", total: orders.size,
  title: nil,          # optional
  icon: nil,           # defaults to the kind's icon
  kind: "info",        # info, success, warning or error
  after: 5,            # show nothing for the first 5 seconds (default 0), so quick operations show no balloon
  every: 0.5,          # update the balloon at most once per 0.5 seconds (the default)
  replaces: nil)       # the balloon it takes the place of, see below

orders.each do |order|
  import(order)
  progress.advance     # or progress.advance(n), progress.count = n
end
progress.text = "Importing order lines" # text and title can change too
progress.finish        # shows it at 100% and lets it close like any balloon
```

The first change after `after` seconds shows the balloon; later changes update it, each carrying the latest count, text
and title. `finish` shows it complete and lets it time out; `close` removes it at once. Either ends it: later changes,
`finish` and `close` do nothing. A progress that was never shown broadcasts nothing at all. `shown?` tells whether it
was.

### Replacing a balloon

`Signum.signal`, `info`, `success`, `warning`, `error` and `Signum.progress` take `replaces:`, a signal or a progress
whose balloon the new one takes the place of: when the new balloon is first shown, the old one is removed. Only
balloons are replaced; stored signals keep their drawer items. `replaces:` assumes the same receiver, and the replaced
balloon must already have been broadcast (a signal created before the work's transaction, say).

```ruby
started = Signum.info(Current.user, text: "Import started")
progress = Signum.progress(Current.user, text: "Importing orders", total: orders.size, after: 5, replaces: started)
# ...
Signum.success(Current.user, text: "Import done", replaces: progress)
```

What a progress stands for on screen is its own balloon once shown (also when finished, until it times out), and
before that what it replaces. So started, progress and done are one balloon whether the import was quick (the progress
was never shown, and "done" replaces "started") or slow. A progress that is replaced stands for nothing afterwards: it
is replaced only once, and if it was still running, later changes, `finish` and `close` do nothing.

### Balloon and body ids

Every balloon sits in a wrapper whose id comes from the `balloon_id` config option, called with the signal. The
default is `signum_balloon_<balloon_token or id>`; a progress has a `balloon_token` instead of an id, which is why
`Signal#balloon_id` and `Progress#balloon_id` exist.

```ruby
Signum.configure do |config|
  config.balloon_id = ->(signal) { "my_balloon_#{signal.balloon_token || signal.id}" }
end
```

If your app overrides `notification_body_id`, keep using `signal.balloon_token || signal.id` in it, as the default
does. A progress has no id, so ids built from `signal.id` alone are the same for all progress balloons, which then
share one body id.

## Development

Each checkout gets its own development environment (a devcontainer with Postgres, Valkey and Selenium), see
`bin/de help`:

```sh
bin/de up                                    # start it, install the gems and prepare the databases
bin/de exec bin/rails test                   # run the tests
bin/de procs                                 # serve the dummy app and watch its styles (Procfile.dev, in mprocs)
bin/de exec bin/rails s -b 0.0.0.0           # or only serve the dummy app
bin/de status                                # its URLs, e.g. http://app.signum-<branch>.orb.local:3000
```

The dummy app's page at `/` has a button per usual notification (info, success, warning, error, a plain signal, a
title, sticky, a custom icon, links, buttons, a count and total, an attachment, to a key kept in this browser's session
and to `:all`), each next to the code it runs (`test/dummy/app/models/demo_sample.rb`). Below them, buttons start a job
showing progress balloons, next to the job's code: fast (only the final notification), slow (a progress balloon after
5 seconds, replaced by the final notification), slow replacing a "Started…" notification, failing halfway (an error
notification replaces the progress) and separate balloons (no `replaces:`). The jobs run in the server process (Active
Job's async adapter). `bin/de procs` rebuilds the styles when they change;
without it, rebuild them with `bin/de exec bin/rails app:tailwindcss:build`.

## Contributing

Contribution directions go here.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
