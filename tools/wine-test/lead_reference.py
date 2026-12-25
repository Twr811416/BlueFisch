"""The new steering (BfLead) as it was written and tested on recorded real fish, for leadparity.py."""
class Controller:
    def __init__(self):
        self.x=self.f=381.
        self.v=self.u=self.bias=0.
        self.old=False
        self.prev=-1.
        self.last=-1.
        self.pending=None
        self.suspect=None
        self.queue=[(-1.,False)]

    def act(self,t,dt,bar,fish,half):
        # Update at image time, then project to the next effective press.
        if self.prev<0: self.prev=t
        delay=.061
        x,v=self.x,self.v
        a=self.prev-delay
        mid=t-delay
        self.queue.append((t,self.old))
        while len(self.queue)>2 and self.queue[1][0]<=a:self.queue.pop(0)
        # Integrate to the measurement, then to actuation.
        for end in (mid,t):
            for i in range(len(self.queue)-1):
                stamp,on=self.queue[i]
                d=min(end,self.queue[i+1][0])-max(a,stamp)
                if d<=0:continue
                acc=(1400 if on else -1400)+self.bias
                x+=d*(v+.5*d*acc)
                v+=d*acc
            if x<half:x,v=half,max(0,-.3*v)
            if x>762-half:x,v=762-half,min(0,-.3*v)
            if end==mid:
                if bar is not None and abs(bar-x)>=55:
                    if self.suspect is not None and abs(bar-self.suspect)<40:
                        x,v=bar,0.
                    self.suspect=bar
                else:
                    self.suspect=None
                if bar is not None and abs(bar-x)<55:
                    e=bar-x
                    x+=.52*e
                    v+=3.2*e
                    self.bias=max(-480,min(480,self.bias+1.3*e))
                self.x,self.v=x,v
                a=mid
        self.prev=t
        if fish is not None:
            d=t-self.last
            if d>.18 or (self.pending is not None and abs(fish-self.pending)<45):
                self.f,self.u=fish,0.
            elif abs(fish-self.f)>60:
                self.pending=fish
                fish=None
            elif d>0:
                self.u=.52*self.u+.48*(fish-self.f)/d
                self.f=fish
            if fish is not None:
                self.last=t
                self.pending=None
        u=max(-450,min(450,self.u)) if t-self.last<.08 else 0.
        target=max(half,min(762-half,self.f+0.09*u))
        r=v
        s=x-target+0.22*r
        self.old=s<0
        self.queue[-1]=(t,self.old)
        return self.old
