import mongoose from 'mongoose';

const projectFileSchema = new mongoose.Schema(
  {
    projectId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Project',
      required: true,
      index: true,
    },
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    path: {
      type: String,
      required: true,
      trim: true,
      maxlength: 120,
    },
    content: {
      type: String,
      default: '',
    },
  },
  { timestamps: true }
);

projectFileSchema.index({ projectId: 1, path: 1 }, { unique: true });

export const ProjectFile = mongoose.model('ProjectFile', projectFileSchema);
