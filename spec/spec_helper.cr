require "spec"
require "http/client"
require "uri"
require "../src/mupdf"

module Fixtures
  extend self

  DIR = "spec/support/pdf"

  def basic_text_path
    path = "#{DIR}/#{basic_text_filename}"
    unless File.exists?(path)
      basic_text { }
    end
    path
  end

  def basic_text(&)
    doc(basic_text_filename) { |file| yield file }
  end

  def basic_text_filename
    "basic-text.pdf"
  end

  def sample_report(&)
    doc(sample_report_filename) { |file| yield file }
  end

  def sample_report_path
    path = "#{DIR}/#{sample_report_filename}"
    unless File.exists?(path)
      sample_report { }
    end
    path
  end

  def sample_report_filename
    "sample-report.pdf"
  end

  def doc(file : String, &)
    Dir.mkdir_p(DIR)
    full_path = "#{DIR}/#{file}"

    unless File.exists? full_path
      HTTP::Client.get URI.parse("https://sample-files.com/downloads/documents/pdf/#{file}") do |response|
        if response.success?
          File.open full_path, "w" do |file|
            IO.copy response.body_io, file
          end
        else
          raise "Could not fetch fixture file (#{response.status}): #{response.body}"
        end
      end
    end

    File.open full_path do |file|
      yield file
    end
  end
end
