# Audio/Video Transcription

Ruby script for converting local audio/video files to MP3 chunks and transcribing them with the OpenAI Audio Transcriptions API.

## Requirements

- Ruby
- `ffmpeg`
- OpenAI API key in `OPENAI_API_KEY`
- Ruby gems:
  - `ffmpeg`
  - `pry`

## Installation

Install system dependency:

```sh
brew install ffmpeg
```

Install Ruby dependencies:

```sh
gem install ffmpeg pry
```

Set your OpenAI API key:

```sh
export OPENAI_API_KEY="your_api_key"
```

## Usage

Put audio or video files in the project directory and run:

```sh
ruby avs.rb
```

The script continuously loops over files in the current directory (polling roughly every 2 seconds). Stop it with Ctrl+C. It skips Ruby files and extensionless files, then:

1. Converts each source file to MP3.
2. Deletes the original source file after successful conversion.
3. Splits the MP3 into 5-minute chunks.
4. Sends each chunk to OpenAI for transcription.
5. Appends transcription text to `transcription.txt` inside an output folder named after the original file.

## Output

For an input file named `meeting.mov`, output is written to a folder like:

```text
meeting/
  meeting_chunk_000.mp3
  meeting_chunk_001.mp3
  transcription.txt
```

## Notes

- The script currently contains `binding.pry`, so execution pauses after MP3 conversion unless you continue from the Pry console.
- Original source files are deleted after successful MP3 conversion.
- Generated folders and transcription files are created next to `avs.rb`.
