# frozen_string_literal: true

require "thor"

module Scetis
  class CLI < Thor
    def initialize(*args)
      super
      @db = DB.new
    end

    desc "hello NAME", "Prints a greeting to NAME"
    method_option :loud, type: :boolean, default: false, aliases: "-l", desc: "Shout the greeting"
    def hello(name)
      message = "Hello, #{name}!"
      puts options[:loud] ? message.upcase : message
    end

    desc "version", "Prints the version of Scetis"
    def version
      puts "Scetis v#{Scetis::VERSION}"
    end

    desc "list", "show all notes"
    def all_notes

    end
  end
end

