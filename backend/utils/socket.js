let io;

function setIO(socketIO) {
  io = socketIO;
}

function getIO() {
  return io;
}

function broadcastSlotUpdate(parkingId, slot) {
  if (io) {
    io.emit("slotUpdate", { parkingId, slot });
  }
}

module.exports = { setIO, getIO, broadcastSlotUpdate };
