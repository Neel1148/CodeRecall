import mongoose from 'mongoose';

const memoryCardSchema = new mongoose.Schema(
  {
    topicId: { type: String, required: true },
    intervalDays: { type: Number, default: 1 },
    easeFactor: { type: Number, default: 2.5 },
    nextReviewAt: { type: Date, default: Date.now },
    lastScore: { type: Number, default: 0 },
  },
  { _id: false }
);

const progressSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      unique: true,
    },
    completedLessonIds: { type: [String], default: [] },
    totalSubmissions: { type: Number, default: 0 },
    totalChecksPassed: { type: Number, default: 0 },
    totalChecksAttempted: { type: Number, default: 0 },
    independentCompletions: { type: Number, default: 0 },
    totalHintsUsed: { type: Number, default: 0 },
    streakDays: { type: Number, default: 1 },
    dailyMinutes: { type: Number, default: 0 },
    memoryCards: { type: [memoryCardSchema], default: [] },
  },
  { timestamps: true }
);

export const Progress = mongoose.model('Progress', progressSchema);
