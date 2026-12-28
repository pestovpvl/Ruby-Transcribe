require 'net/http'
require 'uri'
require 'json'

API_KEY = ENV["OPENAI_API_KEY"]
API_URI = URI.parse("https://api.openai.com/v1/audio/transcriptions")
abort "OPENAI_API_KEY is missing" if API_KEY.to_s.empty?

class FileProcessor
  def initialize(path)
    media_extensions = [".mp4", ".mov", ".avi", ".mkv", ".flv", ".wmv", ".mp3", ".wav", ".m4a", ".aac", ".flac", ".ogg", ".opus", ".webm"]
    if File.exist?(path) && media_extensions.include?(File.extname(path).downcase)
      @path = path
      @request = Net::HTTP::Post.new(API_URI)
      @request["Authorization"] = "Bearer #{API_KEY}"
    else
      @path = nil
    end
  end

  def create_mp3_file
    # Create folder for output if it doesn't exist
    if @path.nil? || !File.exist?(@path)
      return nil
    end

    file_full_name = File.basename(@path)
    file_name = File.basename(@path, ".*")
    file_mp3_name = "#{file_name}.mp3"
    results_folder = "results"
    Dir.mkdir(results_folder) unless Dir.exist?(results_folder)

    @folder_name = File.join(results_folder, file_name.gsub(/[^0-9A-Za-z.\-]/, '_'))
    file_mp3_path = File.join(@folder_name, file_mp3_name)

    Dir.mkdir(@folder_name) unless Dir.exist?(@folder_name)

    success = system("ffmpeg", "-i", @path, "-vn", "-ar", "44100", "-ac", "2", "-b:a", "192k", file_mp3_path)

    if success
      puts "Converted #{@path} to #{file_mp3_path}"
      if File.exist?(@path)
        dir = File.dirname(@path)
        timestamp = Time.now.strftime("%Y%m%d%H%M%S")
        handled_name = File.join(dir, "handled_#{timestamp}_#{file_full_name}")
        puts "Renaming original file #{@path} to #{handled_name}"
        File.rename(@path, handled_name)
      end
      return file_mp3_path
    else
      puts "Failed to convert #{@path}"
      return nil
    end
  end

  def split_to_chunks(mp3_path)
    file_name = File.basename(mp3_path, ".*")
    chunk_prefix = File.join(@folder_name, "#{file_name}_chunk_")

    # Split the MP3 file into 5-minute chunks
    success = system("ffmpeg", "-i", mp3_path, "-f", "segment", "-segment_time", "300", "-c", "copy", "#{chunk_prefix}%03d.mp3")
    if success
      File.delete(mp3_path) if File.exist?(mp3_path)
      puts "Split #{mp3_path} into chunks in folder #{@folder_name}"
      return @folder_name
    else
      puts "Failed to split #{mp3_path}"
      return nil
    end
  end

  def transcribe_chunk(chunk)
    puts "Transcribing #{chunk}..."
    file_path = File.join(@folder_name, chunk)
    
    file = File.open(file_path)
    @request.set_form([
      ["file", file],
      ["model", "gpt-4o-transcribe"]],
        "multipart/form-data"
    )

    response = Net::HTTP.start(API_URI.hostname, API_URI.port, use_ssl: true) do |http|
      http.request(@request)
    end

    unless response.is_a?(Net::HTTPSuccess)
      raise "Transcription failed: #{response.code} #{response.body}"
    end

    JSON.parse(response.body)["text"]
  ensure
    file&.close
  end

  def text_generate(text)
    # Implement text generation logic here, e.g., using OpenAI's API
    if text.to_s.strip.empty?
      puts "No text to generate from."
      return
    end

    if text_file_path = File.join(@folder_name, "transcription.txt")
      File.open(text_file_path, "a") do |file|
        file.puts(text)
      end
      puts "Appended transcribed text to #{text_file_path}"
    else
      puts "Failed to create transcription file."
    end
  end
end

loop do
  Dir.children(".").each do |path|
    next unless File.file?(path)
    next if File.extname(path).downcase == ".rb" || File.extname(path).downcase == ""
    next if path.start_with?("handled_")

    file_processor = FileProcessor.new(path)
    mp3_path = file_processor.create_mp3_file

    if mp3_path
      output_folder = file_processor.split_to_chunks(mp3_path)
      Dir.children(output_folder).sort.each do |chunk|
        chunk_text = file_processor.transcribe_chunk(chunk)
        file_processor.text_generate(chunk_text)
      end
    end
  end

  sleep 10
end