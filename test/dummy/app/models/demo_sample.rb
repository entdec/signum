# The demo page's samples of the usual notifications. The page shows each sample's code, and its button runs that
# same code (fixed code, chosen by name, never input), with `user` the demo user and `key` a key kept in this
# browser's session.
class DemoSample
  Sample = Data.define(:name, :label, :code)

  ALL = [
    Sample.new("info", "Info", 'Signum.info(user, text: "We\'re still here!")'),
    Sample.new("success", "Success", 'Signum.success(user, text: "The Eagle has landed!")'),
    Sample.new("warning", "Warning", 'Signum.warning(user, text: "Running low on fuel")'),
    Sample.new("error", "Error", 'Signum.error(user, text: "Houston, we have a problem!")'),
    Sample.new("signal", "Plain signal", 'Signum.signal(user, text: "Hello world!")'),
    Sample.new("title", "With a title", 'Signum.info(user, title: "Export", text: "Your export is ready")'),
    Sample.new("sticky", "Sticky", 'Signum.signal(user, title: "Sticky", text: "Stays until you close it", sticky: true)'),
    Sample.new("icon", "Custom icon", 'Signum.signal(user, title: "Icon", text: "An icon of its own", icon: "fa-solid fa-rocket fa-lg")'),
    Sample.new("links", "Links", <<~RUBY.chomp),
      Signum.info(user, text: "Read more", links: [
        {title: "Rails", url: "https://rubyonrails.org"},
        {title: "Turbo", url: "https://turbo.hotwired.dev"}
      ])
    RUBY
    Sample.new("buttons", "Buttons", <<~RUBY.chomp),
      Signum.success(user, text: "Have a look", buttons: [
        {title: "Rails", url: "https://rubyonrails.org"},
        {title: "Turbo", url: "https://turbo.hotwired.dev"}
      ])
    RUBY
    Sample.new("count", "Count and total", 'Signum.success(user, title: "Halfway", text: "75 of 150 done", count: 75, total: 150)'),
    Sample.new("attachment", "Attachment", <<~RUBY.chomp),
      notes = {io: StringIO.new("Notes from the demo page\\n"), content_type: "text/plain", filename: "notes.txt"}
      Signum.success(user, text: "Your notes", attachments: [notes])
    RUBY
    Sample.new("key", "To a key", 'Signum.info(key, text: "For this browser\'s session only")'),
    Sample.new("all", "To :all", 'Signum.info(:all, text: "For every page")')
  ].freeze

  def self.find(name) = ALL.find { |sample| sample.name == name }

  # Runs the sample's code
  def self.run(sample, user:, key:)
    eval(sample.code, binding, __FILE__, __LINE__) # rubocop:disable Security/Eval
  end
end
