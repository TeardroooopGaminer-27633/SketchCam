import java.awt.AWTException;
import java.awt.Rectangle;
import java.awt.Robot;
import java.awt.Toolkit;
import java.awt.image.BufferedImage;
import java.io.File;
import java.util.concurrent.LinkedBlockingQueue;

Robot robot;
Rectangle screenRect;
PImage previewImage;
PImage appIcon;

boolean isRecording = false;
boolean isExporting = false;
boolean isChoosingFolder = false;
int frameCountSaved = 0;
int targetFps = 30;
String exportDirPath = "";

LinkedBlockingQueue<FrameJob> saveQueue = new LinkedBlockingQueue<FrameJob>();
Thread writerThread;
volatile boolean keepWriterRunning = true;

class FrameJob {
  PImage img;
  String path;

  FrameJob(PImage img, String path) {
    this.img = img;
    this.path = path;
  }
}

void setup() {
  size(640, 360);
  frameRate(targetFps);

  // Attach data/icon.png to the window and taskbar icon if present
  File iconFile = new File(dataPath("icon.png"));
  if (iconFile.exists()) {
    appIcon = loadImage("icon.png");
    if (appIcon != null) {
      surface.setIcon(appIcon);
    }
  } else {
    println("Optional icon not found at: " + iconFile.getAbsolutePath());
  }

  new File(savePath("frames")).mkdirs();
  new File(savePath("Videos")).mkdirs();

  try {
    robot = new Robot();
    screenRect = new Rectangle(Toolkit.getDefaultToolkit().getScreenSize());
  } catch (AWTException e) {
    e.printStackTrace();
  }

  startWriterThread();
}

void startWriterThread() {
  writerThread = new Thread(new Runnable() {
    public void run() {
      while (keepWriterRunning) {
        try {
          FrameJob job = saveQueue.take();
          job.img.save(job.path);
        } catch (InterruptedException e) {
          Thread.currentThread().interrupt();
          break;
        }
      }

      while (!saveQueue.isEmpty()) {
        FrameJob job = saveQueue.poll();
        if (job != null) {
          job.img.save(job.path);
        }
      }
    }
  });
  writerThread.setDaemon(true);
  writerThread.start();
}

void draw() {
  background(20);

  if (isExporting) {
    fill(255, 200, 0);
    textAlign(CENTER, CENTER);
    text("Exporting MP4.", width / 2, height / 2);
    return;
  }

  if (isChoosingFolder) {
    fill(100, 200, 255);
    textAlign(CENTER, CENTER);
    text("Select an export folder in the dialog...", width / 2, height / 2);
    return;
  }

  if (isRecording && robot != null) {
    BufferedImage raw = robot.createScreenCapture(screenRect);
    PImage captured = new PImage(raw);
    previewImage = captured;

    image(previewImage, 0, 0, width, height);

    String filePath = savePath("frames/frame_" + nf(frameCountSaved, 6) + ".tga");
    saveQueue.offer(new FrameJob(captured, filePath));
    frameCountSaved++;

    fill(220, 30, 30);
    noStroke();
    ellipse(28, 28, 18, 18);

    fill(255);
    textAlign(LEFT, CENTER);
    text("REC | Frames: " + frameCountSaved + " | Queue: " + saveQueue.size(), 48, 28);
  } else {
    if (previewImage != null) {
      image(previewImage, 0, 0, width, height);
      fill(0, 140);
      rect(0, 0, width, height);
    }

    fill(255);
    textAlign(CENTER, CENTER);
    text("SPACE: Start / Stop Recording\nE: Choose folder & export MP4", width / 2, height / 2);
  }
}

void keyPressed() {
  if (isExporting || isChoosingFolder) return;

  if (key == ' ') {
    isRecording = !isRecording;
    if (isRecording) {
      frameCountSaved = 0;
      println("Recording started...");
    } else {
      println("Recording stopped. Total frames captured: " + frameCountSaved);
    }
  } else if ((key == 'e' || key == 'E') && !isRecording) {
    if (frameCountSaved == 0) {
      println("No frames recorded yet.");
      return;
    }
    isChoosingFolder = true;
    selectFolder("Choose where to export SketchCam video", "onExportFolderSelected");
  }
}

public void onExportFolderSelected(File selection) {
  isChoosingFolder = false;

  if (selection == null) {
    println("Export cancelled (no folder selected).");
    return;
  }

  exportDirPath = selection.getAbsolutePath();
  isExporting = true;
  thread("exportVideoTask");
}

void exportVideoTask() {
  try {
    while (!saveQueue.isEmpty()) {
      Thread.sleep(50);
    }

    File videosDir = new File(exportDirPath);
    videosDir.mkdirs();

    String timestamp = year() + "-" + nf(month(), 2) + "-" + nf(day(), 2) + "_"
                     + nf(hour(), 2) + "-" + nf(minute(), 2) + "-" + nf(second(), 2);
    String outputFile = new File(videosDir, "SketchCam_" + timestamp + ".mp4").getAbsolutePath();

    String inputPattern = savePath("frames/frame_%06d.tga");

    File localFfmpeg = new File(savePath("data/ffmpeg.exe"));
    String ffmpegBin = localFfmpeg.exists() ? localFfmpeg.getAbsolutePath() : "ffmpeg";

    String[] cmd = {
      ffmpegBin,
      "-y",
      "-framerate", str(targetFps),
      "-i", inputPattern,
      "-c:v", "libx264",
      "-pix_fmt", "yuv420p",
      "-crf", "18",
      outputFile
    };

    ProcessBuilder pb = new ProcessBuilder(cmd);
    pb.inheritIO();
    Process p = pb.start();
    int exitCode = p.waitFor();

    if (exitCode == 0) {
      println("Export complete -> " + outputFile);
    } else {
      println("FFmpeg exited with code: " + exitCode);
    }
  } catch (Exception e) {
    e.printStackTrace();
  } finally {
    isExporting = false;
  }
}

void dispose() {
  keepWriterRunning = false;
  if (writerThread != null) {
    writerThread.interrupt();
  }
}
