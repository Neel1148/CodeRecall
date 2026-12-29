import mongoose from 'mongoose';

const executionJobSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    language: {
      type: String,
      enum: ['dart', 'flutter_web', 'node', 'express', 'mongodb'],
      required: true,
    },
    status: {
      type: String,
      enum: ['queued', 'running', 'completed', 'failed'],
      default: 'queued',
    },
    stdout: { type: String, default: '' },
    stderr: { type: String, default: '' },
    diagnostics: { type: [mongoose.Schema.Types.Mixed], default: [] },
    exitCode: { type: Number, default: null },
  },
  { timestamps: true }
);

export const ExecutionJob = mongoose.model('ExecutionJob', executionJobSchema);
