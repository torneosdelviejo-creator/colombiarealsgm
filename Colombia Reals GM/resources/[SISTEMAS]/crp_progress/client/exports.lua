function startProgress(duration, label, opts)
    return Progress.start(duration, label, opts)
end

function stopProgress(cancelled)
    return Progress.stop(cancelled)
end

function isProgressActive()
    return Progress.isActive()
end

function getProgressFraction()
    return Progress.getFraction()
end
