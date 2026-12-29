"""Generic driver additions (writer B): a scroll wheel. Line units, as older steps use them."""
import time

import Quartz

import macax


def _wheel(point, dy, dx, steps, pause):
    macax.post_mouse(Quartz.kCGEventMouseMoved, point)
    time.sleep(0.05)
    for _ in range(steps):
        if dx:
            w = Quartz.CGEventCreateScrollWheelEvent2(None, Quartz.kCGScrollEventUnitLine, 2, 0, int(dx), 0)
        else:
            w = Quartz.CGEventCreateScrollWheelEvent(None, Quartz.kCGScrollEventUnitLine, 1, int(dy))
        Quartz.CGEventSetFlags(w, 0)
        Quartz.CGEventPost(Quartz.kCGHIDEventTap, w)
        time.sleep(pause)


def scroll(point, dy, steps=1, pause=0.02):
    """Scroll at a screen point; dy < 0 goes down, in lines per step."""
    _wheel(point, dy, 0, steps, pause)


def scroll_x(point, dx, steps=1, pause=0.02):
    """Scroll sideways at a screen point; dx > 0 shows what is to the left."""
    _wheel(point, 0, dx, steps, pause)


def swipe_x(point, dx, steps=30, unit=Quartz.kCGScrollEventUnitPixel, shift=False):
    """Scroll sideways in other ways: pixels, or the wheel with Shift held, as a mouse without a ball does."""
    macax.post_mouse(Quartz.kCGEventMouseMoved, point)
    time.sleep(0.05)
    for _ in range(steps):
        if shift:
            w = Quartz.CGEventCreateScrollWheelEvent(None, unit, 1, int(dx))
            Quartz.CGEventSetFlags(w, Quartz.kCGEventFlagMaskShift)
        else:
            w = Quartz.CGEventCreateScrollWheelEvent2(None, unit, 2, 0, int(dx), 0)
            Quartz.CGEventSetFlags(w, 0)
        Quartz.CGEventPost(Quartz.kCGHIDEventTap, w)
        time.sleep(0.02)
    if shift:
        macax.release_modifiers()


def trackpad_x(point, dx, steps=30):
    """A two-finger swipe sideways: continuous pixel events with the phases of a gesture."""
    macax.post_mouse(Quartz.kCGEventMouseMoved, point)
    time.sleep(0.05)
    for i in range(steps + 1):
        phase = 1 if i == 0 else 4 if i == steps else 2
        w = Quartz.CGEventCreateScrollWheelEvent2(None, Quartz.kCGScrollEventUnitPixel, 2, 0, int(dx), 0)
        Quartz.CGEventSetFlags(w, 0)
        Quartz.CGEventSetIntegerValueField(w, Quartz.kCGScrollWheelEventIsContinuous, 1)
        Quartz.CGEventSetIntegerValueField(w, Quartz.kCGScrollWheelEventScrollPhase, phase)
        Quartz.CGEventPost(Quartz.kCGHIDEventTap, w)
        time.sleep(0.02)
